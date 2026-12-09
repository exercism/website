class Forum::Post::Create
  include Mandate

  initialize_with :thread, :user, :content_markdown, reply_to_post: nil

  def call
    raise Forum::PostNotInThreadError if reply_to_post && reply_to_post.thread_id != thread.id
    raise Forum::PostDeletedError if reply_to_post&.deleted?
    raise Forum::PostPendingModerationError if reply_to_post && !reply_to_post.shown_to_others?

    # Locking the thread gives each post the next number with no clashes.
    # Deleted posts keep their numbers, so posts_count can be lower.
    # The lock reloads the thread, so a thread that was closed or deleted a
    # moment ago refuses the reply.
    post = thread.with_lock do
      raise Forum::ThreadDeletedError if thread.deleted?
      raise Forum::ThreadClosedError unless thread.accepts_replies_from?(user)

      # A new post can change who helped, so the thread is scored for reputation again.
      thread.update_column(:reputation_awarded, false)
      thread.posts.create!(user:, content_markdown:, reply_to_post:, number: thread.last_post_number + 1)
    end

    thread.update_posters_later
    Moderation::Moderate.(post)
    post.copy_remote_images_later
    Forum::Thread::UpdateReading.(thread, user, post.number)
    Forum::Thread::AutoWatch.(thread, user)
    Forum::Draft.where(user:, key: Forum::Draft.reply_key(thread)).destroy_all
    post
  end
end
