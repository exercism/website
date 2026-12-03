# One check of a piece of content by Jev, kept so we can see how it scores.
class ModerationCheck < ApplicationRecord
  enum :result_status, { passed: 0, flagged: 1, unavailable: 2 }, prefix: :result

  belongs_to :content, polymorphic: true
end
