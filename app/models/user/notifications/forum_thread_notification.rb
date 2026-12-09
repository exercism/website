# A new thread in a forum category the user watches. watched_category_key is
# the category they watch, which is the thread's category or its parent.
class User::Notifications::ForumThreadNotification < User::Notification
  include User::Notifications::AboutForumPost

  params :post, :watched_category_key

  def watched_category = Forum::Category.find_by(key: watched_category_key)
end
