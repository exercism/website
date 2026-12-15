class Forum::Post::Create
  include Mandate

  initialize_with :thread, :user, :content_markdown, reply_to_post: nil

  def call
    post = create_post!
    after_create(post)
    post
  end

  private
  # Locking the thread gives each post the next number with no clashes.
  # The lock reloads the thread, so a thread that was locked a moment ago
  # refuses the reply, and one deleted a moment ago raises RecordNotFound.
  # Deleting and moving posts lock the thread too, so the post being
  # replied to is checked under the lock. Rendering a long post takes a
  # while, so it happens before the lock.
  def create_post!
    content_html = Markdown::ParseForForum.(content_markdown)

    thread.with_lock do
      raise Forum::ThreadLockedError unless thread.accepts_replies_from?(user)

      check_reply_to_post!

      # last_post_number is never lowered, so a deleted or moved post's number is
      # never given out again.
      number = thread.last_post_number + 1
      post = thread.posts.create!(user:, content_markdown:, content_html:, reply_to_post:, number:)

      # A new post can change who helped, so the thread is scored for reputation
      # again. The new post is the thread's last post, which the lists and
      # "Thread at a glance" show at once. Only the People column waits for
      # Forum::Thread::UpdatePosters.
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
    thread.record_activity!(post.created_at)
    thread.update_posters_later
    Moderation::Moderate.(post)
    post.copy_remote_images_later
    post.fetch_link_titles_later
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
