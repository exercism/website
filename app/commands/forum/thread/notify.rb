# Tells people about a new thread, in the dropdown and by email. Its posts,
# the opening post included, notify people through Forum::Post::Notify.
# Someone mentioned in the opening post who also watches the category gets
# both notifications.
class Forum::Thread::Notify
  include Mandate

  queue_as :notifications

  initialize_with :thread

  def call = Forum::Thread::NotifyCategoryWatchers.(thread)
end
