# Tells people about a new post, in the dropdown and by email. Each person
# hears about a post once, through the most specific reason they have: a
# mention, then a new thread in a category they watch, then a new post in a
# thread they watch. Each step leaves out the people an earlier step notified
# (see Forum::Post::RetrieveNotifiableUsers).
#
# The notification pipeline then holds back the email for a while, and skips
# it if the user reads the notification, turns off that kind of forum email,
# or the post is deleted in the meantime.
class Forum::Post::Notify
  include Mandate

  queue_as :notifications

  initialize_with :post

  def call
    notify_mentioned_users!
    notify_category_watchers!
    notify_thread_watchers!
  end

  private
  def notify_mentioned_users! = Forum::Post::NotifyMentionedUsers.(post)
  def notify_category_watchers! = Forum::Post::NotifyCategoryWatchers.(post)
  def notify_thread_watchers! = Forum::Post::NotifyThreadWatchers.(post)
end
