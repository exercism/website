# The one place that changes the moderation status of a piece of content.
# It uses update_column so that moderating never bumps updated_at.
class Moderation::UpdateContentStatus
  include Mandate

  LOGGED = %w[flagged approved rejected].freeze
  DECISIONS = %w[approved rejected].freeze
  RELEASING = %w[skipped checked approved].freeze

  initialize_with :content, :status, :actor, reason: nil

  def call
    ActiveRecord::Base.transaction do
      write_status!
      log_action!
      close_open_items!
    end

    release_notifications!
  end

  private
  def write_status!
    return if content.moderation_status == new_status

    content.update_column(:moderation_status, new_status)
  end

  memoize
  def new_status
    status.to_s.tap do |value|
      raise ArgumentError, "Unknown moderation status: #{value}" unless content.class.moderation_statuses.key?(value)
    end
  end

  def log_action!
    return unless new_status.in?(LOGGED)

    ModerationAction.create!(actor:, user: content.moderation_author, subject: content, action: "content_#{new_status}", reason:)
  end

  # Approving dismisses the reports, so each reporter's history counts them as dismissed.
  def close_open_items!
    return unless new_status.in?(DECISIONS)

    content.moderation_items.open_items.find_each do |item|
      if approving?
        item.close!(state: :dismissed, actor:)
      else
        item.close!(state: :resolved, actor:, resolution: new_status)
      end
    end
  end

  def release_notifications!
    return unless new_status.in?(RELEASING)

    Moderation::ReleaseNotifications.(content)
  end

  def approving? = new_status == "approved"
end
