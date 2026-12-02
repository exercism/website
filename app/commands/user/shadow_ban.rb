class User::ShadowBan
  include Mandate

  initialize_with :user, :actor

  def call
    User::EnsureRestrictable.(user, actor)
    return if user.shadow_banned?

    ActiveRecord::Base.transaction do
      user.update!(shadow_banned_at: Time.current, shadow_banned_by_id: actor.id)
      ModerationAction.create!(actor:, user:, action: "shadow_ban")
    end
  end
end
