class ModerationAction < ApplicationRecord
  ACTIONS = %w[none purgatory approved disabled content_flagged content_approved content_rejected dismissed edit_approved
               edit_rejected].freeze

  belongs_to :actor, class_name: "User"
  belongs_to :user
  belongs_to :subject, polymorphic: true, optional: true

  validates :action, inclusion: { in: ACTIONS }

  def description = I18n.t("moderation.actions.#{action}")
end
