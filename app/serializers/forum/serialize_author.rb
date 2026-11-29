# Public forum responses are cached for a short time, so the avatar, flair and
# reputation are embedded to save the client a request per author. The
# reputation is formatted the way the site's other components show it ("1.2k").
# profile_url is null for users without a public profile, so the client only
# links names that lead somewhere. Callers that serialize lists preload
# the users' profiles to avoid a query per author.
class Forum::SerializeAuthor
  include Mandate

  initialize_with :user

  def call
    return nil if user.nil?

    {
      handle: user.handle,
      avatar_url: user.avatar_url,
      flair: user.flair,
      reputation: user.formatted_reputation,
      profile_url: user.profile ? Exercism::Routes.profile_url(user) : nil
    }
  end
end
