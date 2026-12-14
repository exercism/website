# Works out the people in the list's People column, and the thread's last post
# again (Forum::Thread::UpdateLastPost). Creating a post, deleting one, a
# moderator deciding on one and its author going into or out of purgatory or
# being disabled defer this (Forum::Thread#update_posters_later), so the People
# column lags behind by the job's delay. Creating a post and
# Forum::Thread::UpdateCounts set the last post straight away.
#
# The participants are up to five user ids, as on Discourse: the thread's
# starter first, then the people who posted most, with the last poster last.
# Every reader sees the same column, so it names only the authors of posts that
# everyone sees as normal (Forum::Post.shown_to_others). A reply waiting for Jev
# would otherwise tell readers that someone posted something being checked.
class Forum::Thread::UpdatePosters
  include Mandate

  queue_as :background

  MAX_PARTICIPANTS = 5

  initialize_with :thread

  def call
    Forum::Thread::UpdateLastPost.(thread)
    thread.update_columns(participant_ids:)
    Forum::Thread::NotifyReaders.(thread)
  end

  private
  memoize
  def posts_shown_to_others = thread.posts.shown_to_others

  def participant_ids
    starter = posts_shown_to_others.where(number: 1).pick(:user_id)
    last = posts_shown_to_others.reorder(number: :desc).pick(:user_id)
    room = MAX_PARTICIPANTS - [starter, last].compact.uniq.size
    [starter, *frequent_poster_ids.excluding(starter, last).first(room), last].compact.uniq
  end

  # Ties go to whoever posted first.
  def frequent_poster_ids
    posts_shown_to_others.reorder(nil).group(:user_id).
      order(Arel.sql("COUNT(*) DESC, MIN(forum_posts.number) ASC")).
      pluck(:user_id)
  end
end
