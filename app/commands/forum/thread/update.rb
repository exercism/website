# Moves a thread to another category, sets which track and exercise (or which
# language) it is about, and locks or pins it. Moderators use it to sort and look after
# threads. Only the keys that are given change. Changing the track clears the
# exercise, unless a new one is given, because an exercise belongs to one
# track. Closing or pinning a thread that already is leaves its time alone.
class Forum::Thread::Update
  include Mandate

  UNCHANGED = Object.new.freeze

  initialize_with :thread, category: nil, track: UNCHANGED, exercise: UNCHANGED, locale: UNCHANGED,
    locked: UNCHANGED, pinned: UNCHANGED

  def call
    moved_from = nil
    thread.with_lock do
      moved_from = thread.category
      thread.category = category if category
      set_track_and_exercise
      thread.locale = locale unless locale == UNCHANGED
      thread.locked_at = flag_time(locked, thread.locked_at) unless locked == UNCHANGED
      thread.pinned_at = flag_time(pinned, thread.pinned_at) unless pinned == UNCHANGED
      thread.save!
    end
    Forum::Thread::NotifyReaders.(thread, moved_from:)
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
