class User::EnsureRestrictable
  include Mandate

  initialize_with :user, :actor

  def call
    raise User::CannotBeRestrictedError if user.id == actor.id
    raise User::CannotBeRestrictedError if [User::IHID_USER_ID, User::SYSTEM_USER_ID].include?(user.id)
  end
end
