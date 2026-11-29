# Public forum responses are cached for a short time, so the avatar and flair
# are embedded to save the client a request per author. Reputation changes
# too often to embed. The client fetches it from /api/v2/users/:handle.
class Forum::SerializeAuthor
  include Mandate

  initialize_with :user

  def call
    return nil if user.nil?

    {
      handle: user.handle,
      avatar_url: user.avatar_url,
      flair: user.flair
    }
  end
end
