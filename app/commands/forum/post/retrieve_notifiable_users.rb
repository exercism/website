# Narrows a list of user ids to the people who may hear about a post. These
# people are left out:
# - everyone, if the post or its thread is deleted,
# - the post's author,
# - anyone who muted the thread,
# - anyone who already has a notification about this post, so each person
#   hears about a post once (see Forum::Post::Notify),
# - anyone who can't see the thread's category (see Forum::Category's
#   audiences). A post held for moderation hides its thread from others, but
#   its notifications wait for the check (see moderated_content), so that
#   doesn't leave anyone out.
class Forum::Post::RetrieveNotifiableUsers
  include Mandate

  initialize_with :post, :user_ids

  def call
    return [] if post.deleted? || thread.deleted?

    ids = user_ids.uniq - [post.user_id] - muted_ids - notified_ids
    User.where(id: ids).includes(:data).select { |user| thread.category.visible_to?(user) }
  end

  private
  delegate :thread, to: :post

  def muted_ids = Forum::ThreadWatch.where(thread:, watching: false).pluck(:user_id)

  def notified_ids
    User::Notification.where(type: User::Notifications::AboutForumPost::TYPES,
      moderated_content_type: Forum::Post.polymorphic_name, moderated_content_id: post.id).pluck(:user_id)
  end
end
