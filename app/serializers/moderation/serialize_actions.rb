# Rows of the moderation log. Load the actions with their actor and user.
class Moderation::SerializeActions
  include Mandate

  initialize_with :actions

  def call
    actions.map do |action|
      {
        id: action.id,
        description: action.description,
        actor_handle: action.actor.handle,
        user_handle: action.user.handle,
        reason: action.reason,
        created_at: action.created_at.iso8601
      }
    end
  end
end
