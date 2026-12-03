# The tracks that a thread can be about, for the forum's pickers and filters.
class Forum::SerializeTracks
  include Mandate

  initialize_with :tracks

  def call = tracks.map { |track| { slug: track.slug, title: track.title, icon_url: track.icon_url } }
end
