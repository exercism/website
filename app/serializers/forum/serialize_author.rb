# The reputation is a number, so that the page can shorten it in the reader's
# locale ("1.2k"). flairs and the reputation are columns on users, so they cost
# no queries. profile_url is null for users without a public profile, so the pages
# only link names that lead somewhere. Callers that serialize lists preload the
# users' profiles to avoid a query per author. Reputation and flairs mean nothing
# on the system and ghost users, so they have neither.
class Forum::SerializeAuthor
  include Mandate

  initialize_with :user

  def call
    return nil if user.nil?

    {
      handle: user.handle,
      avatar_url: user.avatar_url,
      flairs: internal_user? ? [] : user.flairs,
      reputation: internal_user? ? nil : user.reputation,
      profile_url: user.profile ? Exercism::Routes.profile_url(user) : nil
    }
  end

  private
  def internal_user? = user.system? || user.ghost?
end
