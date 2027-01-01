class Forum::Post::Notify
  include Mandate

  queue_as :notifications

  initialize_with :post

  def call
    notify_mentioned_users!
    notify_thread_watchers!
  end

  private
  def notify_mentioned_users! = Forum::Post::NotifyMentionedUsers.(post)
  def notify_thread_watchers! = Forum::Post::NotifyThreadWatchers.(post)
end
