# Tells the people who watch a new thread's category, or its parent if the
# category is an area, about the thread (User::Notifications::ForumThreadNotification).
# Watching a category means hearing about its new threads, so this only runs
# for a thread's opening post.
class Forum::Post::NotifyCategoryWatchers
  include Mandate

  initialize_with :post

  def call
    return unless post.number == 1

    recipients.each do |user|
      User::Notification::Create.(user, :forum_thread, post:, watched_category_key: watched_categories[user.id].key)
    end
  end

  private
  delegate :thread, to: :post

  def recipients = Forum::Post::RetrieveNotifiableUsers.(post, watched_categories.keys)

  # The user ids of the people who watch the thread's category or its parent,
  # with the category they watch. The area wins if they watch both.
  memoize
  def watched_categories
    category = thread.category
    watches = Forum::CategoryWatch.where(category: [category.parent, category].compact)
    watches.sort_by { |watch| watch.category == category ? 1 : 0 }.to_h { |watch| [watch.user_id, watch.category] }
  end
end
