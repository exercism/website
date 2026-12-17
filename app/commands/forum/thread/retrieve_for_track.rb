class Forum::Thread::RetrieveForTrack
  include Mandate

  initialize_with :track, count: 3

  def call = Forum::Thread::Retrieve.(track:, per: count).includes(:user, :last_post_user)
end
