# The tracks offered by the forum's track pickers, serialized. The list is the
# same for everyone, so one copy is cached for 12 hours, and a newly active
# track will appear within that time.
class Forum::RetrieveTracks
  include Mandate

  CACHE_KEY = "forum:tracks".freeze

  def call
    Rails.cache.fetch(CACHE_KEY, expires_in: 12.hours) do
      Forum::SerializeTracks.(Track.active.order(:title))
    end
  end
end
