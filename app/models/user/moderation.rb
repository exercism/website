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

  # Working out the trust level takes several queries, so each user object works it out once.
  # Reloading the user, or changing their moderation status, clears it.
  def trust_level = @trust_level ||= Moderation::TrustLevel.(self)

  # This is deliberately narrow. It asks only whether the user is trusted, so it skips the costlier
  # maturing checks that trust_level runs for everyone who isn't trusted. Callers that only need this
  # answer, such as the rate limits, stay cheap. If the full level is already worked out, we reuse it.
  def trusted?
    return @trust_level == :trusted if @trust_level

    @trusted = Moderation::TrustLevel.new(self).trusted? if @trusted.nil?
    @trusted
  end

  def clear_trust_level!
    @trust_level = nil
    @trusted = nil
  end

  def reload(*)
    clear_trust_level!
    @purgatory_started_at = nil
    super
  end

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

  # The status this user's new or edited content has until Jev has checked it.
  # A trusted author's content is not checked, an untrusted author's content is hidden
  # while it waits, and a maturing author's content shows while it waits.
  def provisional_content_status
    return :skipped if trusted?
    return :unchecked_presume_unsafe if untrusted?

    :unchecked_presume_safe
  end

  def disabled? = moderation_disabled?
  def in_purgatory? = moderation_purgatory?

  # When the user last went into purgatory, or nil if they have been there since before moderation.
  def purgatory_started_at
    return nil unless in_purgatory?

    @purgatory_started_at ||= ModerationAction.where(user_id: id, action: "purgatory").maximum(:created_at)
  end

  # iHiD and the system user are never restricted, and count as trusted.
  def moderation_exempt? = id.in?([User::IHID_USER_ID, User::SYSTEM_USER_ID])

  # The ghost user holds what every reset or deleted account wrote, so restricting it
  # would hide all of that. It isn't exempt, so a report about one of its posts
  # still reaches a moderator.
  def moderation_restrictable? = !moderation_exempt? && !ghost?

  # A moderator has set this status, so the system never overrides it.
  def moderation_decided? = moderation_approved? || moderation_disabled?

  def untrusted? = trust_level == :untrusted
  def maturing? = trust_level == :maturing

  # Disabled users and the exempt users are never flagged.
  def moderation_ignored? = disabled? || moderation_exempt?

  def can_report? = !disabled? && !untrusted?

  # Reports are still recorded for users who are already in purgatory, but they do not enter it again.
  def can_enter_purgatory? = moderation_none? && moderation_restrictable?
end
