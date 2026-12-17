# The one place that changes the moderation status of a user.
# It uses update_column so that moderating never bumps updated_at.
class Moderation::UpdateUserStatus
  include Mandate

  DECISIONS = %w[approved disabled].freeze
  RESTRICTED = %w[purgatory disabled].freeze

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
      hide_content!
      restore_content!
      hold_content_items!
      reopen_content_items!
    end

    content_author_status_changed!
    hold_notifications!
    release_notifications!
    notify_moderators!
  end

  private
  # The kinds of content update anything that depends on their author's status,
  # such as which forum threads are listed.
  def content_author_status_changed!
    Moderation.content_classes.each { |klass| klass.moderation_author_status_changed!(user, from: previous_status) }
  end

  def guard_restrictable!
    return unless entering_purgatory? || disabling?

    Moderation::EnsureRestrictable.(user, actor)
  end

  # The user's trust level depends on their status, so it is worked out again after the change.
  def change_status!
    user.update_column(:moderation_status, new_status)
    user.clear_trust_level!
  end

  # A decision about the user settles the items about the user. Items about their posts stay for a moderator to decide.
  def close_user_items!
    return unless new_status.in?(DECISIONS)

    ModerationItem.open_items.for_users.where(user:).find_each do |item|
      item.close!(state: :resolved, actor:, resolution: new_status)
    end
  end

  # Disabling hides everything the user wrote, and enabling them brings it back.
  def hide_content!
    return unless disabling?

    Moderation::HideContentByAuthor.(user)
  end

  def restore_content!
    return unless enabling?

    Moderation::RestoreContentByAuthor.(user)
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

  # While a user is in purgatory or disabled, the unread notifications about their content go back to pending.
  def hold_notifications!
    return unless restricting?

    Moderation::HoldNotifications.(notifications_about_user)
  end

  # Activate checks each notification again, so one about content that is still flagged stays held.
  def release_notifications!
    return unless unrestricting?

    Moderation::ReleaseNotifications.(notifications_about_user)
  end

  def log_action! = ModerationAction.create!(actor:, user:, action: new_status, reason: reason.presence)
  def notify_moderators! = Moderation::NotifyModerators.()
  def content_items = ModerationItem.for_content.where(user:)
  def notifications_about_user = Moderation::RetrieveNotificationsAboutUser.(user)

  def purgatory_by_moderator? = entering_purgatory? && actor.id != User::SYSTEM_USER_ID

  # A moderator has approved or disabled the user, so the system doesn't put them in purgatory.
  def overruling_moderator? = entering_purgatory? && user.moderation_decided?

  def entering_purgatory? = new_status == "purgatory"
  def disabling? = new_status == "disabled"
  def enabling? = previous_status == "disabled" && !disabling?
  def restricting? = new_status.in?(RESTRICTED)
  def unrestricting? = previous_status.in?(RESTRICTED) && !restricting?

  # The first call is in the guards of call, before the change overwrites the status.
  memoize
  def previous_status = user.moderation_status

  memoize
  def new_status = status.to_s
end
