# Works out the thread's post and like counts and its last post again, and
# defers working out its People column.
# posts_count is the number of posts everyone sees, the same posts a signed-out
# visitor pages through (Forum::Post.listed_for): the opening post always, even
# once it is deleted or hidden, so the pages can take one off it to count the
# replies, and the replies that aren't waiting for Jev or by a disabled author.
# last_visible_post_number is the number of the last of those posts.
# The likes count the posts that are shown (see Forum::Post.shown). A post being
# created, moderated, deleted or moved calls this, and disabling a post's author,
# or enabling them again, calls it for each thread they posted in.
class Forum::Thread::UpdateCounts
  include Mandate

  queue_as :background

  initialize_with :thread

  def call
    thread.with_lock do
      thread.update_columns(**Forum::Post.everyone_sees_counts(thread.id), likes_count: shown_posts.sum(:likes_count))
      Forum::Thread::UpdateLastPost.(thread)
    end
    thread.update_posters_later
    Forum::Thread::NotifyReaders.(thread)
  end

  private
  def shown_posts = Forum::Post.shown.where(thread_id: thread.id)
end
