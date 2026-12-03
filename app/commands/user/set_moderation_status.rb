# The one place that changes the moderation status of a user.
# It uses update_columns so that moderating never bumps updated_at.
class User::SetModerationStatus
  include Mandate

  DECISIONS = %w[approved disabled].freeze

  initialize_with :user, :status, :actor, reason: nil

  def call
    raise ArgumentError, "Unknown moderation status: #{new_status}" unless User.moderation_statuses.key?(new_status)

    change_to_new_status if allowed? && user.moderation_status != new_status
  end

  private
  memoize
  def new_status = status.to_s

  def change_to_new_status
    left_purgatory = user.in_purgatory?

    ActiveRecord::Base.transaction do
      user.update_columns(moderation_status: new_status, **legacy_columns)
      ModerationAction.create!(actor:, user:, action: new_status, reason: reason.presence)
      close_open_items if new_status.in?(DECISIONS)
    end

    Moderation::ReleaseNotifications.(user) if left_purgatory && new_status.in?(%w[none approved])
  end

  def close_open_items
    ModerationItem.open_items.where(user:).includes(:subject, :user).find_each do |item|
      item.close!(state: :resolved, actor:, resolution: new_status)
    end
  end

  # Returns false when the change should be skipped, and raises when it is forbidden.
  def allowed?
    if new_status == "purgatory"
      raise User::CannotBeRestrictedError, "Only the system can put a user in purgatory." unless actor.id == User::SYSTEM_USER_ID
      return false if user.moderation_approved? || user.disabled?
    end

    User::EnsureRestrictable.(user, actor) if new_status.in?(%w[purgatory disabled])
    true
  end

  # The old columns stay in step until a later release removes them,
  # so the previous release still sees the right state if we roll back.
  def legacy_columns
    now = Time.current
    {
      disabled_at: new_status == "disabled" ? now : nil,
      shadow_banned_at: new_status == "purgatory" ? now : nil,
      shadow_banned_by_id: new_status == "purgatory" ? actor.id : nil
    }
  end
end
