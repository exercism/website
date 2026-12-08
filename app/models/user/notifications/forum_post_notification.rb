# A new post in a forum thread the user watches, or in a category they watch.
# A post numbered 1 is a new thread. watched_category_key is the key of the
# category the user watches when they hear about the post through a category,
# and is nil for a watched thread.
# Forum::Post::NotifyWatchers creates these.
class User::Notifications::ForumPostNotification < User::Notification
  params :post, :watched_category_key

  # The URL goes to the post, and the path is the thread's, so that opening
  # the thread at any post marks the notification read (see
  # Forum::Thread::UpdateReading).
  before_validation on: :create do
    self.path = self.class.path_for(thread)
  end

  def self.path_for(thread) = Exercism::Routes.forum_thread_path(thread.slug, thread)

  # Opening the link marks the notification read (see ApplicationController).
  def url = Exercism::Routes.forum_thread_post_url(thread.slug, thread, post.number, notification_uuid: uuid)

  def i18n_params = { author_handle: post.user.handle, thread_title: thread.title }

  def image_type = :avatar
  def image_url = post.user.avatar_url
  def moderated_content = post
  def guard_params = "Forum::Post##{post.id}"

  # The post may have been deleted, or the user may have lost access to the
  # thread, in the minutes before the email goes.
  def email_should_send? = super && post_visible?

  delegate :thread, to: :post

  def watched_category = watched_category_key && Forum::Category.find_by(key: watched_category_key)

  private
  def post_visible? = !post.deleted? && !thread.deleted? && thread.visible_to?(user)
end
