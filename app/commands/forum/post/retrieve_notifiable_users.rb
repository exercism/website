# Narrows a list of user ids to the people who may hear about a post. These
# people are left out:
# - everyone, if the post is a deleted opening post, or its author is disabled
#   (a disabled author's posts show to others as deleted),
# - the post's author,
# - anyone who muted the thread,
# - unless skip_notified is false, anyone who already has a mention or
#   new-post notification about this post, so each person hears about a post
#   once (see Forum::Post::Notify),
# - anyone who can't see the thread. If the post itself is held for
#   moderation, it may be what holds the thread back, and its notifications
#   wait for the check (see User::Notifications::AboutForum#moderated_content),
#   so then only the category's audience counts.
# - anyone who can't use the forum yet. Before it opens (see
#   Forum.available_to?), only admins can.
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

  def can_see_thread?(user)
    post.holds_notifications? ? thread.category.visible_to?(user) : thread.visible_to?(user)
  end

  def muted_ids = Forum::ThreadWatch.where(thread:, watching: false).pluck(:user_id)

  def notified_ids
    User::Notification.where(type: NOTIFIED_TYPES,
      moderated_content_type: Forum::Post.polymorphic_name, moderated_content_id: post.id).pluck(:user_id)
  end
end
