class Forum::Post::Create
  include Mandate

  initialize_with :thread, :user, :content_markdown, reply_to_post: nil

  def call
    post = create_post!
    after_create(post)
    post
  end

  private
  # Render the HTML before taking the lock, because rendering is slow.
  # The lock reloads the thread, so a thread that was locked or deleted a moment ago refuses the reply.
  def create_post!
    content_html = Markdown::ParseForForum.(content_markdown)

    thread.with_lock do
      raise Forum::ThreadLockedError unless thread.accepts_replies_from?(user)

      check_reply_to_post!

      number = thread.last_post_number + 1
      post = thread.posts.create!(user:, content_markdown:, content_html:, reply_to_post:, number:)

      # Set reputation_awarded back to false, because a new post can change who helped.
      thread.update_columns(
        reputation_awarded: false,
        last_post_number: number,
        last_posted_at: post.created_at,
        last_post_user_id: post.user_id
      )
      post
    end
  end

  def after_create(post)
    thread.update_posters_later
    Moderation::Moderate.(post)
    Forum::Post::CopyRemoteImages.defer(post)
    LinkTitle::FetchForContent.defer(post)
    Forum::Thread::UpdateReading.(thread, user, post.number)
    Forum::Thread::AutoWatch.(thread, user)
    Forum::Draft.where(user:, key: Forum::Draft.reply_key(thread)).destroy_all
    Forum::Post::Notify.defer(post)
  end

  def check_reply_to_post!
    return unless reply_to_post

    reply_to_post.reload
    raise Forum::PostNotInThreadError if reply_to_post.thread_id != thread.id
    raise Forum::PostDeletedError if reply_to_post.deleted?
    raise Forum::PostPendingModerationError unless reply_to_post.shown_to_others?
  rescue ActiveRecord::RecordNotFound
    raise Forum::PostDeletedError
  end
end
