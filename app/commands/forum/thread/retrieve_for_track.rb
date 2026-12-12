# The latest public threads about a track, for the track page. A thread is about
# a track when its track key is set. A track with no threads gets an empty list.
class Forum::Thread::RetrieveForTrack
  include Mandate

  initialize_with :track, count: 3

  def call = Forum::Thread::Retrieve.(track:, per: count).includes(:user, :last_post_user)
end
