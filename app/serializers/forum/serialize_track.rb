# A track as the forum shows it: in a thread's label, the track pickers and
# the filters.
class Forum::SerializeTrack
  include Mandate

  initialize_with :track

  def call = { slug: track.slug, title: track.title, icon_url: track.icon_url }
end
