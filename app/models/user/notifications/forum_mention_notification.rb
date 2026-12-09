# A forum post that mentions the user.
class User::Notifications::ForumMentionNotification < User::Notification
  include User::Notifications::AboutForumPost

  params :post
end
