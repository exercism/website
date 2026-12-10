# What the three forum notifications share. Each one is about a post: a new
# thread in a category the user watches (ForumThreadNotification), a new post
# in a thread they watch (ForumPostNotification), or a post that mentions them
# (ForumMentionNotification). Forum::Post::Notify decides who gets which.
module User::Notifications::AboutForumPost
  extend ActiveSupport::Concern

  # The forum's notification types, most specific first. Someone who qualifies
  # for more than one about the same post gets only the first.
  TYPES = %w[
    User::Notifications::ForumMentionNotification
    User::Notifications::ForumThreadNotification
    User::Notifications::ForumPostNotification
  ].freeze

  included do
    # The URL goes to the post, and the path is the thread's, so that opening
    # the thread at any post marks the notification read (see
    # Forum::Thread::UpdateReading).
    before_validation on: :create do
      self.path = User::Notifications::AboutForumPost.path_for(thread)
    end

    delegate :thread, to: :post
  end

  def self.path_for(thread) = Exercism::Routes.forum_thread_path(thread.slug, thread)

  # Opening the link marks the notification read (see ApplicationController).
  def url = Exercism::Routes.forum_thread_post_url(thread.slug, thread, post.number, notification_uuid: uuid)

  def i18n_params = { author_handle: post.user.handle, thread_title: thread.title, category_name: thread.category.name }

  def image_type = :avatar
  def image_url = post.user.avatar_url
  def moderated_content = post
  def guard_params = "Forum::Post##{post.id}"

  # In the minutes before the email goes, the post may have been deleted,
  # flagged or hidden because its author was disabled, or the user may have
  # lost access to the thread. Deleting a reply or a thread deletes its
  # notifications, so only a deleted opening post is left to check.
  def email_should_send? = super && post.content_visible_to?(user)
end
