# If Jev checked text that was never saved, the check has an author and no content.
class ModerationCheck < ApplicationRecord
  enum :result_status, { passed: 0, flagged: 1, unavailable: 2 }, prefix: :result

  belongs_to :user
  belongs_to :content, polymorphic: true, optional: true
end
