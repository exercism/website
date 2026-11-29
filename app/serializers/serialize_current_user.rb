# The signed-in user, as the forum's front-end needs them for its header,
# menus and permissions.
class SerializeCurrentUser
  include Mandate

  initialize_with :user

  def call
    {
      handle: user.handle,
      name: user.name,
      avatar_url: user.avatar_url,
      flair: user.flair,
      reputation: user.reputation,
      formatted_reputation: user.formatted_reputation,
      locale: user.locale,
      theme: user.preferences&.theme || "light",
      insiders_status: user.insiders_status,
      is_insider: user.insider?,
      onboarded: user.onboarded?,
      roles: {
        is_admin: user.admin?,
        is_maintainer_admin: user.maintainer_admin?,
        is_maintainer: user.maintainer?,
        is_moderator: user.moderator?,
        is_staff: user.staff?,
        is_mentor: user.mentor?,
        is_forum_staff: Forum.staff?(user)
      },
      links: {
        profile: user.profile? ? Exercism::Routes.profile_url(user) : nil,
        onboarding: user.onboarded? ? nil : Exercism::Routes.user_onboarding_url
      }
    }
  end
end
