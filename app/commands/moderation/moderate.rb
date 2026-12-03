# Moderation::Moderate is the normal entry point into moderation.
# Every command that creates or edits content a user wrote calls it after saving.
# It sets how the content shows while it waits, and schedules the check.
#
# Untrusted authors' content is hidden until Jev passes it, maturing authors' content
# stays visible while Jev checks it, and trusted authors' content is not checked.
class Moderation::Moderate
  include Mandate

  initialize_with :record, edited: false

  def call
    return if already_decided?
    return skip_record! if trusted_author?

    hold_record!
    check_later!
  end

  private
  # A moderator is deciding on this record or has rejected it, so we leave it alone.
  # A new record that is already checked or skipped needs nothing more. An edit always needs a new decision.
  def already_decided?
    return true if record.moderation_flagged? || record.moderation_rejected?
    return false if edited

    record.moderation_checked? || record.moderation_skipped?
  end

  def hold_record!
    change_status!(untrusted_author? ? :unchecked_presume_unsafe : :unchecked_presume_safe)
  end

  def trusted_author? = author_trust_level == :trusted
  def untrusted_author? = author_trust_level == :untrusted
  def skip_record! = change_status!(:skipped)
  def check_later! = Moderation::CheckContent.defer(record:)

  def change_status!(status) = Moderation::UpdateContentStatus.(record, status, User.system_user)

  memoize
  def author_trust_level = record.moderation_author.trust_level
end
