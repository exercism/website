# Tells the people who watch a new thread's category, or its parent if the
# category is an area, about the thread (User::Notifications::ForumThreadNotification).
#
# If the opening post is held for moderation, the thread is held back from
# others, and the notifications wait with the post until it is cleared (see
# User::Notifications::AboutForum#moderated_content).
class Forum::Thread::NotifyCategoryWatchers
  include Mandate

  initialize_with :thread

  def call
    recipients.each do |user|
      User::Notification::Create.(user, :forum_thread, thread:, watched_category_key: watched_categories[user.id].key)
    end
  end

  private
  def recipients
    Forum::Post::RetrieveNotifiableUsers.(thread.first_post, watched_categories.keys, skip_notified: false)
  end

  # The user ids of the people who watch the thread's category or its parent,
  # with the category they watch. The area wins if they watch both.
  memoize
  def watched_categories
    category = thread.category
    watches = Forum::CategoryWatch.where(category: [category.parent, category].compact)
    watches.sort_by { |watch| watch.category == category ? 1 : 0 }.to_h { |watch| [watch.user_id, watch.category] }
  end
end
