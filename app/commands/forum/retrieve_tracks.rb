class Forum::RetrieveTracks
  include Mandate

  def call
    Forum::SerializeTracks.(Track.active.order(:title))
  end
end
