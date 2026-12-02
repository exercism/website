# The latest public threads in a track's forum category, for the track page.
# A track with no category has no threads.
class Forum::Thread::RetrieveForTrack
  include Mandate

  initialize_with :track, count: 3

  def call
    return Forum::Thread.none unless category

    Forum::Thread::Retrieve.(category:, per: count)
  end

  private
  memoize
  def category = Forum::Category.from_path("programming/#{track.slug}")
end
