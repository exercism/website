class User::RemoveShadowBan
  include Mandate

  initialize_with :user, :actor

  def call
    return unless user.shadow_banned?

    ActiveRecord::Base.transaction do
      user.update!(shadow_banned_at: nil, shadow_banned_by_id: nil)
      ModerationAction.create!(actor:, user:, action: "unshadow_ban")
    end
  end
end
