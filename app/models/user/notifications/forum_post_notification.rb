# A new post in a forum thread the user watches.
class User::Notifications::ForumPostNotification < User::Notification
  include User::Notifications::AboutForum

  params :post

  delegate :thread, to: :post
end
