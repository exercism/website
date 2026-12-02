class User::SetModerationStatus
  include Mandate

  initialize_with :user, :status, :actor, reason: nil

  def call
    status = self.status.to_s
    raise ArgumentError, "Unknown moderation status: #{status}" unless User.moderation_statuses.key?(status)

    change_to(status) if allowed?(status) && user.moderation_status != status
  end

  private
  def change_to(status)
    ActiveRecord::Base.transaction do
      user.update!(moderation_status: status, **legacy_columns(status))
      ModerationAction.create!(actor:, user:, action: status, reason: reason.presence)
      # TODO: Delete the user's held content here once content types use Moderatable.
    end
  end

  # Returns false when the change should be skipped, and raises when it is forbidden.
  def allowed?(status)
    if status == "purgatory"
      raise User::CannotBeRestrictedError, "Only the system can put a user in purgatory." unless actor.id == User::SYSTEM_USER_ID
      return false if user.moderation_approved? || user.disabled?
    end

    User::EnsureRestrictable.(user, actor) if status.in?(%w[purgatory disabled])
    true
  end

  # The old columns stay in step until a later release removes them,
  # so the previous release still sees the right state if we roll back.
  def legacy_columns(status)
    now = Time.current
    {
      disabled_at: status == "disabled" ? now : nil,
      shadow_banned_at: status == "purgatory" ? now : nil,
      shadow_banned_by_id: status == "purgatory" ? actor.id : nil
    }
  end
end
