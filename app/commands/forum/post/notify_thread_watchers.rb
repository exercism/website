# Tells the people who watch the post's thread about the post
# (User::Notifications::ForumPostNotification).
#
# To stop a busy thread sending an email for every reply, someone who already
# has an unread notification about the thread hears nothing more until they
# have read it (see Forum::Thread::UpdateReading).
class Forum::Post::NotifyThreadWatchers
  include Mandate

  initialize_with :post

  def call
    recipients.each { |user| User::Notification::Create.(user, :forum_post, post:) }
  end

  private
  delegate :thread, to: :post

  def recipients = Forum::Post::RetrieveNotifiableUsers.(post, watcher_ids - unread_ids)

  memoize
  def watcher_ids = Forum::ThreadWatch.watching.where(thread:).pluck(:user_id)

  def unread_ids
    User::Notification.pending_or_unread.
      where(type: User::Notifications::AboutForumPost::TYPES, user_id: watcher_ids,
        path: User::Notifications::AboutForumPost.path_for(thread)).
      pluck(:user_id)
  end
end
