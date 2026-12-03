class Moderation::EnsureRestrictable
  include Mandate

  initialize_with :user, :actor

  def call
    raise User::CannotBeRestrictedError if user.id == actor.id
    raise User::CannotBeRestrictedError if user.moderation_exempt?
  end
end
