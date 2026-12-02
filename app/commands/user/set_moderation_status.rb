class User::SetModerationStatus
  include Mandate

  initialize_with :user, :status, :actor, reason: nil

  def call
    status = self.status.to_s
    raise ArgumentError, "Unknown moderation status: #{status}" unless User.moderation_statuses.key?(status)

    User::EnsureRestrictable.(user, actor) unless status == "none"
    return if user.moderation_status == status

    ActiveRecord::Base.transaction do
      user.update!(moderation_status: status, **legacy_columns(status))
      ModerationAction.create!(actor:, user:, action: status, reason: reason.presence)
    end
  end

  private
  # The old columns stay in step until a later release removes them,
  # so the previous release still sees the right state if we roll back.
  def legacy_columns(status)
    now = Time.current
    {
      disabled_at: status == "disabled" ? now : nil,
      shadow_banned_at: status.in?(%w[pending shadow_banned]) ? now : nil,
      shadow_banned_by_id: status.in?(%w[pending shadow_banned]) ? actor.id : nil
    }
  end
end
