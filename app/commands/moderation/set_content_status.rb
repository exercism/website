# The one place that changes the moderation status of a piece of content.
# It uses update_column so that moderating never bumps updated_at.
# The actor is only needed for flagged, approved and rejected, which are logged. Other statuses accept nil.
class Moderation::SetContentStatus
  include Mandate

  LOGGED = %w[flagged approved rejected].freeze
  DECISIONS = %w[approved rejected].freeze
  RELEASING = %w[skipped checked approved].freeze

  initialize_with :content, :status, :actor, reason: nil

  def call
    ActiveRecord::Base.transaction do
      write_status
      log_action if new_status.in?(LOGGED)
      close_open_items if new_status.in?(DECISIONS)
    end

    Moderation::ReleaseNotifications.(content) if new_status.in?(RELEASING)
  end

  private
  def write_status
    content.update_column(:moderation_status, new_status) unless content.moderation_status == new_status
  end

  memoize
  def new_status
    status.to_s.tap do |value|
      raise ArgumentError, "Unknown moderation status: #{value}" unless content.class.moderation_statuses.key?(value)
    end
  end

  def log_action
    ModerationAction.create!(actor:, user: content.moderation_author, subject: content, action: "content_#{new_status}", reason:)
  end

  # Approving dismisses the reports, so each reporter's history counts them as dismissed.
  def close_open_items
    content.moderation_items.open_items.find_each do |item|
      if new_status == "approved"
        item.close!(state: :dismissed, actor:)
      else
        item.close!(state: :resolved, actor:, resolution: new_status)
      end
    end
  end
end
