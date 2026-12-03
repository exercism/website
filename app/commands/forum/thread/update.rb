# Moves a thread to another category, and sets which track and exercise it is
# about. Moderators use it to sort threads. Only the keys that are given
# change. Changing the track clears the exercise, unless a new one is given,
# because an exercise belongs to one track.
class Forum::Thread::Update
  include Mandate

  UNCHANGED = Object.new.freeze

  initialize_with :thread, category: nil, track: UNCHANGED, exercise: UNCHANGED

  def call
    raise Forum::ThreadDeletedError if thread.deleted?

    thread.with_lock do
      thread.category = category if category
      set_track_and_exercise
      thread.save!
    end
    thread
  end

  private
  def set_track_and_exercise
    thread.exercise = nil if track != UNCHANGED && track != thread.track
    thread.track = track unless track == UNCHANGED
    thread.exercise = exercise unless exercise == UNCHANGED
  end
end
