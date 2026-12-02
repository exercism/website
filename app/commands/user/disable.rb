class User::Disable
  include Mandate

  initialize_with :user

  def call
    user.update!(disabled_at: Time.current) unless user.disabled?
  end
end
