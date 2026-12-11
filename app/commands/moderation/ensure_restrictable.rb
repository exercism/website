class Moderation::EnsureRestrictable
  include Mandate

  initialize_with :user, :actor

  def call
    raise User::CannotBeRestrictedError if user.id == actor.id
    raise User::CannotBeRestrictedError unless user.moderation_restrictable?
  end
end
