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

  # Sort by specificity before index_by, which keeps the last watch, so each person's narrowest list wins.
  memoize
  def watches
    Forum::CategoryWatch.covering(
      thread.category,
      track_id: thread.track_id, exercise_id: thread.exercise_id, locale: thread.locale, general: thread.track_id.nil?
    ).sort_by(&:specificity).index_by(&:user_id)
  end
end
