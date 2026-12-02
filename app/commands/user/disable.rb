class User::Disable
  include Mandate

  initialize_with :user, :actor

  def call
    User::EnsureRestrictable.(user, actor)
    return if user.disabled?

    ActiveRecord::Base.transaction do
      user.update!(disabled_at: Time.current)
      ModerationAction.create!(actor:, user:, action: "disable")
    end
  end
end
