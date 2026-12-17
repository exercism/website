# Disabled users, from Moderation::RetrieveDisabledUsers, which also selects when each was last acted on.
class Moderation::SerializeDisabledUsers
  include Mandate

  initialize_with :users

  def call
    users.map do |user|
      {
        handle: user.handle,
        name: user.name,
        latest_action_at: user[:latest_action_at]&.iso8601,
        links: {
          # A user without a public profile has no page to link to.
          profile: user.profile? ? Exercism::Routes.profile_path(user.handle) : nil,
          enable: Exercism::Routes.reverse_api_moderation_user_path(user.handle)
        }
      }
    end
  end
end
