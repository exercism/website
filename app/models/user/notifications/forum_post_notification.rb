# A new post in a forum thread the user watches.
class User::Notifications::ForumPostNotification < User::Notification
  include User::Notifications::AboutForumPost

  params :post
end
