# If Jev checked text that isn't saved yet, the check has an author and no record.
class ModerationCheck < ApplicationRecord
  enum :result_status, { passed: 0, flagged: 1, unavailable: 2 }, prefix: :result

  belongs_to :user
  belongs_to :record, polymorphic: true, optional: true
end
