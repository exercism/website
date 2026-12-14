# A new thread in a forum category the user watches. watched_category_key is
# the category they watch, which is the thread's category or its parent. If they
# watch only part of it, such as one track, watched_filter says which part (see
# Forum::CategoryWatch#filter).
#
# The notification shows the thread's opening post, and waits with it while it
# is held for moderation, as the thread is then held back from others.
class User::Notifications::ForumThreadNotification < User::Notification
  include User::Notifications::AboutForum

  params :thread, :watched_category_key

  def post = thread.first_post

  def guard_params = "Forum::Thread##{thread.id}"

  def watched_category = Forum::Category.find_by(key: watched_category_key)

  # Older notifications have no filter.
  def watched_filter = params["watched_filter"].to_h.symbolize_keys

  def watched_list_name = Forum::CategoryWatch.new(category: watched_category, **watched_filter).list_name
end
