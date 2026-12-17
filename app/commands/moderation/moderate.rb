# Moderation::Moderate is the normal entry point into moderation.
# Every command that creates or edits content a user wrote calls it after saving.
# It sets how the record shows while it waits, and schedules the check.
#
# Untrusted authors' content is hidden until Jev passes it, maturing authors' content
# stays visible while Jev checks it, and trusted authors' content is not checked.
class Moderation::Moderate
  include Mandate

  initialize_with :record, edited: false

  def call
    return if already_decided?

    set_provisional_status!
    hide_if_author_disabled!
    check_later!
  end

  private
  # A moderator is deciding on this record or has rejected it, or its author is
  # disabled, so we leave it alone.
  # A new record that is already checked or skipped needs nothing more. An edit always needs a new decision.
  def already_decided?
    return true if record.moderation_flagged? || record.moderation_rejected? || record.moderation_author_disabled?
    return false if edited

    record.moderation_checked? || record.moderation_skipped?
  end

  def set_provisional_status!
    Moderation::UpdateContentStatus.(record, record.moderation_author.provisional_content_status)
  end

  # A record saved as its author is disabled is hidden with the rest of what
  # they wrote.
  def hide_if_author_disabled!
    return unless record.moderation_author.disabled?

    Moderation::UpdateContentStatus.(record, :author_disabled)
  end

  def check_later!
    return unless record.awaiting_check?

    Moderation::CheckContent.defer(record:)
  end
end
