# Narrows a list of user ids to the people who may hear about a post. These
# people are left out:
# - everyone, if the post is a deleted opening post, or its author is disabled
#   (a disabled author's posts show to others as deleted),
# - the post's author,
# - anyone who muted the thread,
# - anyone who already has a notification about this post, so each person
#   hears about a post once (see Forum::Post::Notify),
# - anyone who can't see the thread. If the post itself is held for
#   moderation, it may be what holds the thread back, and its notifications
#   wait for the check (see moderated_content), so then only the category's
#   audience counts.
class Forum::Post::RetrieveNotifiableUsers
  include Mandate

  initialize_with :post, :user_ids

  def call
    return [] if post.deleted? || post.user.disabled?

    ids = user_ids.uniq - [post.user_id] - muted_ids - notified_ids
    User.where(id: ids).includes(:data).select { |user| can_see_thread?(user) }
  end

  private
  delegate :thread, to: :post

  def can_see_thread?(user)
    post.holds_notifications? ? thread.category.visible_to?(user) : thread.visible_to?(user)
  end

  def muted_ids = Forum::ThreadWatch.where(thread:, watching: false).pluck(:user_id)

  def notified_ids
    User::Notification.where(type: User::Notifications::AboutForumPost::TYPES,
      moderated_content_type: Forum::Post.polymorphic_name, moderated_content_id: post.id).pluck(:user_id)
  end
end
