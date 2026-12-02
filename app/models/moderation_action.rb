class ModerationAction < ApplicationRecord
  ACTIONS = %w[disable enable shadow_ban unshadow_ban].freeze

  belongs_to :actor, class_name: "User"
  belongs_to :user

  validates :action, inclusion: { in: ACTIONS }
end
