# Works out a thread's last post and the people shown in the list's People
# column, from the posts that are shown (see Forum::Post.shown). Creating a post,
# deleting one, a moderator deciding on one and disabling its author defer this
# (Forum::Thread#update_posters_later), so the thread list lags a moment behind.
#
# The participants are up to five user ids, as on Discourse: the thread's
# starter first, then the people who posted most, with the last poster last.
class Forum::Thread::UpdatePosters
  include Mandate

  queue_as :background

  MAX_PARTICIPANTS = 5

  initialize_with :thread

  def call
    return if last_post.nil?

    thread.update_columns(
      last_posted_at: last_post.created_at,
      last_post_user_id: last_post.user_id,
      participant_ids:
    )
  end

  private
  memoize
  def posts = thread.posts.shown

  memoize
  def last_post = posts.reorder(number: :desc).first

  def participant_ids
    starter = posts.where(number: 1).pick(:user_id)
    last = last_post.user_id
    room = MAX_PARTICIPANTS - [starter, last].compact.uniq.size
    [starter, *frequent_poster_ids.excluding(starter, last).first(room), last].compact.uniq
  end

  # Ties go to whoever posted first.
  def frequent_poster_ids
    posts.reorder(nil).group(:user_id).
      order(Arel.sql("COUNT(*) DESC, MIN(forum_posts.number) ASC")).
      pluck(:user_id)
  end
end
