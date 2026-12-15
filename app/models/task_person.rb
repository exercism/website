# Someone a task is waiting on, or someone who has contributed to it.
class TaskPerson < ApplicationRecord
  enum :role, { waiting_on: 0, contributor: 1 }

  belongs_to :task, inverse_of: :people
  belongs_to :user
end
