class Forum::Post::RetrieveNotifiableUsers
  include Mandate

  NOTIFIED_TYPES = %w[
    User::Notifications::ForumMentionNotification
    User::Notifications::ForumPostNotification
  ].freeze

  initialize_with :post, :user_ids, skip_notified: true

  def call
    return [] if post.deleted? || post.moderation_author_disabled?

    ids = user_ids.uniq - [post.user_id] - muted_ids
    ids -= notified_ids if skip_notified
    User.where(id: ids).includes(:data).select { |user| ::Forum.available_to?(user) && can_see_thread?(user) }
  end

  private
  delegate :thread, to: :post

  # Check only the category's audience for a held post, because the held post may be what keeps its thread hidden.
  def can_see_thread?(user)
    post.holds_notifications? ? thread.category.visible_to?(user) : thread.visible_to?(user)
  end

  def muted_ids = Forum::ThreadWatch.where(thread:, watching: false).pluck(:user_id)

  def notified_ids
    User::Notification.where(type: NOTIFIED_TYPES,
      moderated_content_type: Forum::Post.polymorphic_name, moderated_content_id: post.id).pluck(:user_id)
  end
end
