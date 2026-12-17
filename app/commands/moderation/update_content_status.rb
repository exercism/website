# The one place that changes the moderation status of a record.
# It uses update_column so that moderating never bumps updated_at.
# A moderator's decision names the moderator as the actor. Without an actor, the system user is logged.
class Moderation::UpdateContentStatus
  include Mandate

  LOGGED = %w[flagged approved rejected].freeze
  DECISIONS = %w[approved rejected].freeze
  RELEASING = %w[skipped checked approved].freeze

  initialize_with :record, :status, actor: nil, reason: nil

  def call
    raise ArgumentError, "Unknown moderation status: #{new_status}" unless record.class.moderation_statuses.key?(new_status)

    # The items close first, because rejecting a forum post deletes it, and
    # deleting it closes any items still open as "deleted".
    ActiveRecord::Base.transaction do
      close_open_items!
      change_status!
      log_action!
    end

    hold_notifications!
    release_notifications!
    notify_moderators!
  end

  private
  def change_status!
    return if record.moderation_status == new_status
    return keep_for_enabling! if record.moderation_author_disabled?

    record.moderation_actor = actor
    record.update_columns(moderation_status: new_status, moderation_status_before_author_disabled: status_before_hiding)
    record.moderation_status_changed!
  end

  # While its author is disabled, the record stays hidden, and enabling the
  # author gives it the new status.
  def keep_for_enabling!
    record.update_column(:moderation_status_before_author_disabled, record.class.moderation_statuses[new_status])
  end

  def log_action!
    return unless new_status.in?(LOGGED)

    ModerationAction.create!(
      actor: acting_user,
      user: record.moderation_author,
      subject: record,
      action: "content_#{new_status}",
      reason:
    )
  end

  def close_open_items!
    return unless new_status.in?(DECISIONS)

    record.moderation_items.undecided.find_each { |item| item.close!(actor: acting_user, **item_outcome) }
  end

  def hold_notifications!
    return unless new_status.to_sym.in?(Moderatable::HOLDING_NOTIFICATIONS_STATUSES)

    Moderation::HoldNotifications.(notifications_about_record)
  end

  def release_notifications!
    return unless new_status.in?(RELEASING)

    Moderation::ReleaseNotifications.(notifications_about_record)
  end

  # Only these statuses change what the moderation pages show.
  def notify_moderators!
    return unless new_status.in?(LOGGED)

    Moderation::NotifyModerators.()
  end

  # Approving dismisses the reports, so each reporter's history counts them as dismissed.
  def item_outcome
    return { state: :dismissed } if approving?

    { state: :resolved, resolution: new_status }
  end

  def approving? = new_status == "approved"
  def status_before_hiding = new_status == "author_disabled" ? record.class.moderation_statuses[record.moderation_status] : nil
  def notifications_about_record = Moderation::RetrieveNotificationsAboutContent.(record)

  memoize
  def new_status = status.to_s

  memoize
  def acting_user = actor || User.system_user
end
