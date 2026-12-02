class User::Enable
  include Mandate

  initialize_with :user

  def call
    user.update!(disabled_at: nil)
  end
end
