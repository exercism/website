class Forum::Post::Create
  include Mandate

  initialize_with :thread, :user, :content_markdown, reply_to_post: nil

  def call
    raise Forum::ThreadClosedError if thread.closed?
    raise Forum::PostNotInThreadError if reply_to_post && reply_to_post.thread_id != thread.id

    ActiveRecord::Base.transaction do
      # Locking the thread gives each post the next number with no gaps or clashes.
      thread.lock!
      post = thread.posts.create!(user:, content_markdown:, reply_to_post:, number: thread.posts_count + 1)
      thread.update!(last_posted_at: post.created_at, last_post_user: user)
      Forum::Thread::UpdateReading.(thread.reload, user, post.number)
      Forum::Draft.where(user:, key: Forum::Draft.reply_key(thread)).delete_all
      post
    end
  end
end
