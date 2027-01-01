class Forum::Thread::Notify
  include Mandate

  queue_as :notifications

  initialize_with :thread

  def call = Forum::Thread::NotifyCategoryWatchers.(thread)
end
