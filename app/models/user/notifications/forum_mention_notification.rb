# A forum post that mentions the user.
class User::Notifications::ForumMentionNotification < User::Notification
  include User::Notifications::AboutForum

  params :post

  delegate :thread, to: :post
end
