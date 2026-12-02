class ModerationAction < ApplicationRecord
  belongs_to :actor, class_name: "User"
  belongs_to :user

  validates :action, inclusion: { in: User.moderation_statuses.keys }

  def description
    {
      "none" => "Removed restrictions",
      "purgatory" => "Put in purgatory",
      "approved" => "Approved",
      "disabled" => "Disabled"
    }.fetch(action)
  end
end
