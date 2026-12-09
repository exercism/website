# A person in a conversation. profile_url is null for people without a public
# profile, so the page only links names that lead somewhere. Callers that
# serialize lists preload the users' profiles.
class SerializeConversationUser
  include Mandate

  initialize_with :user

  def call
    {
      handle: user.handle,
      name: user.name,
      avatar_url: user.avatar_url,
      flair: user.flair,
      profile_url: user.profile ? Exercism::Routes.profile_url(user) : nil
    }
  end
end
