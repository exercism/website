# Whether a user follows a task. A row with watching false means the user
# chose to unwatch it, and being added to the task again doesn't change that.
class TaskWatch < ApplicationRecord
  belongs_to :task, inverse_of: :watches
  belongs_to :user

  scope :watching, -> { where(watching: true) }
end
