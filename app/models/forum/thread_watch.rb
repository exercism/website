# Whether a user follows a thread. Starting a thread or replying to it watches
# it (Forum::Thread::AutoWatch), and a row with watching false means the user
# muted the thread.
class Forum::ThreadWatch < ApplicationRecord
  belongs_to :user
  belongs_to :thread, class_name: "Forum::Thread"

  scope :watching, -> { where(watching: true) }
end
