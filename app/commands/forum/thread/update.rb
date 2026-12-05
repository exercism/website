# Moves a thread to another category, sets which track and exercise it is
# about, and closes or pins it. Moderators use it to sort and look after
# threads. Only the keys that are given change. Changing the track clears the
# exercise, unless a new one is given, because an exercise belongs to one
# track. Closing or pinning a thread that already is leaves its time alone.
class Forum::Thread::Update
  include Mandate

  UNCHANGED = Object.new.freeze

  initialize_with :thread, category: nil, track: UNCHANGED, exercise: UNCHANGED, closed: UNCHANGED, pinned: UNCHANGED

  def call
    raise Forum::ThreadDeletedError if thread.deleted?

    thread.with_lock do
      thread.category = category if category
      set_track_and_exercise
      thread.closed_at = flag_time(closed, thread.closed_at) unless closed == UNCHANGED
      thread.pinned_at = flag_time(pinned, thread.pinned_at) unless pinned == UNCHANGED
      thread.save!
    end
    thread
  end

  private
  def flag_time(on, current) = on ? (current || Time.current) : nil

  def set_track_and_exercise
    thread.exercise = nil if track != UNCHANGED && track != thread.track
    thread.track = track unless track == UNCHANGED
    thread.exercise = exercise unless exercise == UNCHANGED
  end
end
