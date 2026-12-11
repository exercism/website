# Whether a user follows a thread. Starting a thread or replying to it watches
# it (Forum::Thread::AutoWatch), and a row with watching false means the user
# muted the thread.
class Forum::ThreadWatch < ApplicationRecord
  belongs_to :user
  belongs_to :thread, class_name: "Forum::Thread"

  scope :watching, -> { where(watching: true) }

  after_create { Forum::Thread::UpdateWatchersCount.([thread_id]) }
  after_update { Forum::Thread::UpdateWatchersCount.([thread_id]) if saved_change_to_watching? }
  after_destroy { Forum::Thread::UpdateWatchersCount.([thread_id]) }
end
