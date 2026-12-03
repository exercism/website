# The one place that changes the moderation status of a user.
# It uses update_columns so that moderating never bumps updated_at.
class Moderation::UpdateUserStatus
  include Mandate

  DECISIONS = %w[approved disabled].freeze

  initialize_with :user, :status, :actor, reason: nil

  def call
    raise ArgumentError, "Unknown moderation status: #{new_status}" unless User.moderation_statuses.key?(new_status)
    return unless allowed?
    return if previous_status == new_status

    ActiveRecord::Base.transaction do
      change_status!
      log_action!
      close_open_items!
    end

    release_notifications!
  end

  private
  def close_open_items!
    return unless new_status.in?(DECISIONS)

    ModerationItem.open_items.where(user:).includes(:subject, :user).find_each do |item|
      item.close!(state: :resolved, actor:, resolution: new_status)
    end
  end

  # If the user leaves purgatory, we release their held notifications.
  def release_notifications!
    return unless leaving_purgatory?

    Moderation::ReleaseNotifications.(user)
  end

  # Returns false when the change should be skipped, and raises when it is forbidden.
  def allowed?
    if entering_purgatory?
      raise User::CannotBeRestrictedError, "Only the system can put a user in purgatory." unless actor.id == User::SYSTEM_USER_ID
      return false if user.moderation_decided?
    end

    Moderation::EnsureRestrictable.(user, actor) if entering_purgatory? || disabling?
    true
  end

  # The old columns stay in step until a later release removes them,
  # so the previous release still sees the right state if we roll back.
  def legacy_columns
    {
      disabled_at: disabling? ? changed_at : nil,
      shadow_banned_at: entering_purgatory? ? changed_at : nil,
      shadow_banned_by_id: entering_purgatory? ? actor.id : nil
    }
  end

  def change_status! = user.update_columns(moderation_status: new_status, **legacy_columns)
  def log_action! = ModerationAction.create!(actor:, user:, action: new_status, reason: reason.presence)

  def entering_purgatory? = new_status == "purgatory"
  def disabling? = new_status == "disabled"
  def leaving_purgatory? = previous_status == "purgatory" && new_status.in?(%w[none approved])

  # The first call is in the guards of call, before the change overwrites the status.
  memoize
  def previous_status = user.moderation_status

  memoize
  def new_status = status.to_s

  memoize
  def changed_at = Time.current
end
