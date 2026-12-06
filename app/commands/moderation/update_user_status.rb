# The one place that changes the moderation status of a user.
# It uses update_columns so that moderating never bumps updated_at.
class Moderation::UpdateUserStatus
  include Mandate

  DECISIONS = %w[approved disabled].freeze

  initialize_with :user, :status, :actor, reason: nil

  def call
    raise ArgumentError, "Unknown moderation status: #{new_status}" unless User.moderation_statuses.key?(new_status)
    raise User::CannotBeRestrictedError, "Only the system can put a user in purgatory." if purgatory_by_moderator?
    return if overruling_moderator?

    guard_restrictable!
    return if previous_status == new_status

    ActiveRecord::Base.transaction do
      change_status!
      log_action!
      close_user_items!
      hold_content_items!
      reopen_content_items!
    end

    release_notifications!
    notify_moderators!
  end

  private
  def guard_restrictable!
    return unless entering_purgatory? || disabling?

    Moderation::EnsureRestrictable.(user, actor)
  end

  # The user's trust level depends on their status, so it is worked out again after the change.
  def change_status!
    user.update_columns(moderation_status: new_status, **legacy_columns)
    user.clear_trust_level!
  end

  # A decision about the user settles the items about the user. Items about their posts stay for a moderator to decide.
  def close_user_items!
    return unless new_status.in?(DECISIONS)

    ModerationItem.open_items.for_users.where(user:).find_each do |item|
      item.close!(state: :resolved, actor:, resolution: new_status)
    end
  end

  # A disabled user's posts are hidden anyway, so their items leave the queue until the user is enabled again.
  def hold_content_items!
    return unless disabling?

    content_items.state_open.update_all(state: ModerationItem.states[:author_disabled])
  end

  def reopen_content_items!
    return unless enabling?

    content_items.state_author_disabled.update_all(state: ModerationItem.states[:open])
  end

  # If the user leaves purgatory, we release their held notifications.
  def release_notifications!
    return unless leaving_purgatory?

    Moderation::ReleaseNotifications.(user)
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

  def log_action! = ModerationAction.create!(actor:, user:, action: new_status, reason: reason.presence)
  def notify_moderators! = Moderation::NotifyModerators.()
  def content_items = ModerationItem.for_content.where(user:)

  def purgatory_by_moderator? = entering_purgatory? && actor.id != User::SYSTEM_USER_ID

  # A moderator has approved or disabled the user, so the system doesn't put them in purgatory.
  def overruling_moderator? = entering_purgatory? && user.moderation_decided?

  def entering_purgatory? = new_status == "purgatory"
  def disabling? = new_status == "disabled"
  def enabling? = previous_status == "disabled" && !disabling?
  def leaving_purgatory? = previous_status == "purgatory" && new_status.in?(%w[none approved])

  # The first call is in the guards of call, before the change overwrites the status.
  memoize
  def previous_status = user.moderation_status

  memoize
  def new_status = status.to_s

  memoize
  def changed_at = Time.current
end
