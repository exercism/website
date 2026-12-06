class ModerationAction < ApplicationRecord
  DESCRIPTIONS = {
    "none" => "Removed restrictions",
    "purgatory" => "Put in purgatory",
    "approved" => "Approved",
    "disabled" => "Disabled",
    "content_flagged" => "Flagged a post",
    "content_approved" => "Approved a post",
    "content_rejected" => "Rejected a post",
    "dismissed" => "Dismissed a report"
  }.freeze

  belongs_to :actor, class_name: "User"
  belongs_to :user
  belongs_to :subject, polymorphic: true, optional: true

  validates :action, inclusion: { in: DESCRIPTIONS.keys }

  def description = DESCRIPTIONS.fetch(action)
end
