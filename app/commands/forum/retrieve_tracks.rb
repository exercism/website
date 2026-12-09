# The tracks offered by the forum's track pickers, serialized. The list is the
# same for everyone. Cloudflare and browsers cache the response, so this runs
# rarely and doesn't need a cache of its own.
class Forum::RetrieveTracks
  include Mandate

  def call
    Forum::SerializeTracks.(Track.active.order(:title))
  end
end
