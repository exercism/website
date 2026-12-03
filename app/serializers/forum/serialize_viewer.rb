# The signed-in user, as the forum's pages need them. Nil for a signed-out visitor.
class Forum::SerializeViewer
  include Mandate

  initialize_with :user

  def call
    return nil if user.nil?

    {
      handle: user.handle,
      is_onboarded: user.onboarded?,
      is_moderator: Forum.moderator?(user)
    }
  end
end
