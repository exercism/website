class User::UpdateAvatar
  include Mandate

  initialize_with :user, :avatar, touch_user: true

  def call
    attach_avatar!

    User::IncrementVersion.(user)
  end

  private
  def attach_avatar!
    return user.update!(avatar:) if touch_user

    User.no_touching { user.update!(avatar:) }
  end
end
