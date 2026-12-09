# Tells each person mentioned in the post (User::Notifications::ForumMentionNotification).
# A mention reaches people who don't watch the thread, and it isn't held back
# by an unread notification about the thread, but someone who muted the thread
# hears nothing. After an edit, this runs again, and only people mentioned for
# the first time hear about it, because nobody hears about a post twice.
class Forum::Post::NotifyMentionedUsers
  include Mandate

  queue_as :notifications

  initialize_with :post

  def call
    recipients.each { |user| User::Notification::Create.(user, :forum_mention, post:) }
  end

  private
  def recipients = Forum::Post::RetrieveNotifiableUsers.(post, Forum::Post::RetrieveMentionedUsers.(post).pluck(:id))
end
