class Forum::Post::Create
  include Mandate

  initialize_with :thread, :user, :content_markdown, reply_to_post: nil

  def call
    raise Forum::ThreadDeletedError if thread.deleted?
    raise Forum::ThreadClosedError if thread.closed?
    raise Forum::PostNotInThreadError if reply_to_post && reply_to_post.thread_id != thread.id
    raise Forum::PostDeletedError if reply_to_post&.deleted?

    ActiveRecord::Base.transaction do
      # Locking the thread gives each post the next number with no clashes.
      # Deleted posts keep their numbers, so posts_count can be lower.
      thread.lock!
      post = thread.posts.create!(user:, content_markdown:, reply_to_post:, number: thread.last_post_number + 1)
      thread.update!(last_posted_at: post.created_at, last_post_user: user)
      Forum::Thread::UpdateReading.(thread.reload, user, post.number)
      Forum::Draft.where(user:, key: Forum::Draft.reply_key(thread)).delete_all
      post
    end
  end
end
