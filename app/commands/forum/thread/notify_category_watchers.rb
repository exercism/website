# Tells the people who watch a list that shows a new thread about the thread
# (User::Notifications::ForumThreadNotification). The list can be the thread's
# category, its parent if the category is an area, or either one narrowed to
# the thread's track, exercise or language.
#
# If the opening post is held for moderation, the thread is held back from
# others, and the notifications wait with the post until it is cleared (see
# User::Notifications::AboutForum#moderated_content).
class Forum::Thread::NotifyCategoryWatchers
  include Mandate

  initialize_with :thread

  def call
    recipients.each do |user|
      watch = watches[user.id]
      User::Notification::Create.(user, :forum_thread, thread:, watched_category_key: watch.category.key, watched_filter: watch.filter)
    end
  end

  private
  def recipients
    Forum::Post::RetrieveNotifiableUsers.(thread.first_post, watches.keys, skip_notified: false)
  end

  # One watch for each person, by their user id. If several of their watches
  # match the thread, the narrowest list wins.
  memoize
  def watches
    Forum::CategoryWatch.covering(
      thread.category,
      track_id: thread.track_id, exercise_id: thread.exercise_id, locale: thread.locale, general: thread.track_id.nil?
    ).sort_by(&:specificity).index_by(&:user_id)
  end
end
