# Tells everyone who watches a post's thread, or the thread's category, about
# the post, in the dropdown and by email (User::Notifications::ForumPostNotification).
# A new thread's opening post only reaches the category's watchers, because
# the only person watching a new thread is its author.
#
# These people are left out:
# - the post's author,
# - anyone who muted the thread, even if they watch its category,
# - anyone who can't see the thread's category (see Forum::Category's
#   audiences). A post held for moderation hides its thread from others, but
#   its notifications wait for the check (see moderated_content), so that
#   doesn't leave anyone out,
# - anyone who already has an unread notification about the thread. They hear
#   about the thread again once they have read it, so a busy thread sends one
#   email and not one for every reply.
#
# The notification pipeline then holds back the email for a while, and skips
# it if the user reads the notification, turns off forum emails, or the post
# is deleted in the meantime.
class Forum::Post::NotifyWatchers
  include Mandate

  queue_as :notifications

  initialize_with :post

  def call
    return if post.deleted? || thread.deleted?

    recipients.each do |user|
      User::Notification::Create.(user, :forum_post, post:, watched_category_key: watched_categories[user.id]&.key)
    end
  end

  private
  delegate :thread, to: :post

  def recipients
    ids = (thread_watcher_ids + watched_categories.keys).uniq - [post.user_id] - muted_ids
    ids -= unread_ids(ids)
    User.where(id: ids).includes(:data).select { |user| thread.category.visible_to?(user) }
  end

  memoize
  def thread_watcher_ids = Forum::ThreadWatch.watching.where(thread:).pluck(:user_id)
  def muted_ids = Forum::ThreadWatch.where(thread:, watching: false).pluck(:user_id)

  # The user ids of the people who watch the thread's category, or its parent
  # if it is an area, with the category they watch. The area wins if they watch both.
  memoize
  def watched_categories
    category = thread.category
    watches = Forum::CategoryWatch.where(category: [category.parent, category].compact)
    watches.sort_by { |watch| watch.category == category ? 1 : 0 }.
      to_h { |watch| [watch.user_id, watch.category] }.
      except(*thread_watcher_ids)
  end

  def unread_ids(ids)
    User::Notifications::ForumPostNotification.pending_or_unread.
      where(user_id: ids, path: User::Notifications::ForumPostNotification.path_for(thread)).
      pluck(:user_id)
  end
end
