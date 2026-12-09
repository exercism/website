# The one place that changes the moderation status of a record.
# It uses update_column so that moderating never bumps updated_at.
# A moderator's decision names the moderator as the actor. Without an actor, the system user is logged.
class Moderation::UpdateContentStatus
  include Mandate

  LOGGED = %w[flagged approved rejected].freeze
  DECISIONS = %w[approved rejected].freeze
  HOLDING = %w[flagged rejected].freeze
  RELEASING = %w[skipped checked approved].freeze

  initialize_with :record, :status, actor: nil, reason: nil

  def call
    raise ArgumentError, "Unknown moderation status: #{new_status}" unless record.class.moderation_statuses.key?(new_status)

    ActiveRecord::Base.transaction do
      change_status!
      log_action!
      close_open_items!
    end

    hold_notifications!
    release_notifications!
    notify_moderators!
  end

  private
  def change_status!
    return if record.moderation_status == new_status

    record.update_column(:moderation_status, new_status)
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

  # Flagged content may have been visible while it was checked, so its notifications may already be out.
  # Rejected content may never have been flagged (a report on a trusted author's content only
  # creates a review item), so its notifications may be out too. Nothing releases them after a rejection.
  def hold_notifications!
    return unless new_status.in?(HOLDING)

    Moderation::HoldNotifications.(record)
  end

  def release_notifications!
    return unless new_status.in?(RELEASING)

    Moderation::ReleaseNotifications.(record)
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

  memoize
  def new_status = status.to_s

  memoize
  def acting_user = actor || User.system_user
end
