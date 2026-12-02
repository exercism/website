class User::Enable
  include Mandate

  initialize_with :user, :actor

  def call
    return unless user.disabled?

    ActiveRecord::Base.transaction do
      user.update!(disabled_at: nil)
      ModerationAction.create!(actor:, user:, action: "enable")
    end
  end
end
