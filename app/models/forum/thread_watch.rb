# Whether a user follows a thread. Writing in a thread starts a watch, and a
# row with watching false means the user muted the thread.
class Forum::ThreadWatch < ApplicationRecord
  belongs_to :user
  belongs_to :thread, class_name: "Forum::Thread"

  scope :watching, -> { where(watching: true) }
end
