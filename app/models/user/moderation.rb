# What a user's moderation status and trust level mean for how their content is treated.
# Commands ask these methods about a user and leave the rules here.
module User::Moderation
  extend ActiveSupport::Concern

  included do
    # Only the system puts a user in purgatory. Moderators set approved or disabled.
    enum :moderation_status, { none: 0, purgatory: 1, approved: 2, disabled: 3 }, prefix: :moderation

    scope :in_purgatory, -> { where(moderation_status: :purgatory) }
    scope :in_purgatory_or_disabled, -> { where(moderation_status: %i[purgatory disabled]) }
  end

  def disabled? = moderation_disabled?
  def in_purgatory? = moderation_purgatory?
  def moderation_exempt? = id.in?([User::IHID_USER_ID, User::SYSTEM_USER_ID])

  # A moderator has set this status, so the system never overrides it.
  def moderation_decided? = moderation_approved? || moderation_disabled?

  def trust_level = Moderation::TrustLevel.(self)
  def untrusted? = trust_level == :untrusted
  def maturing? = trust_level == :maturing
  def trusted? = trust_level == :trusted

  # Disabled users and the exempt users are never flagged.
  def moderation_ignored? = disabled? || moderation_exempt?

  # Jev checks content from authors below trusted.
  def content_needs_checking? = !moderation_ignored? && !trusted?

  def can_report? = !disabled? && !untrusted?

  # Reports are still recorded for users who are already in purgatory, but they do not enter it again.
  def can_enter_purgatory? = moderation_none? && !moderation_exempt?

  # What happens when this user's content is flagged, by Jev or by a report.
  # Returns :ignore, :purgatory, :flag_content or :review_only.
  def moderation_flag_outcome
    return :ignore if moderation_ignored?

    case trust_level
    when :untrusted then :purgatory
    when :maturing then :flag_content
    else :review_only
    end
  end
end
