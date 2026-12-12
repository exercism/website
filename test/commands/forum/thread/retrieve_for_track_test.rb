require "test_helper"

class Forum::Thread::RetrieveForTrackTest < ActiveSupport::TestCase
  test "lists the latest public threads about the track" do
    track = create :track, slug: "ruby"
    old = create :forum_thread, track: track, last_posted_at: 2.days.ago
    recent = create :forum_thread, track: track, last_posted_at: 1.hour.ago
    create :forum_thread
    create :forum_thread, track: create(:track, slug: "python")
    create(:forum_thread, track: track, last_posted_at: 1.minute.ago).update_column(:visible, false)

    assert_equal [recent, old], Forum::Thread::RetrieveForTrack.(track).to_a
  end

  test "limits the threads to the count" do
    track = create :track, slug: "ruby"
    3.times { |i| create :forum_thread, track: track, last_posted_at: i.hours.ago }

    assert_equal 2, Forum::Thread::RetrieveForTrack.(track, count: 2).to_a.size
  end

  test "has no threads if none are about the track" do
    track = create :track, slug: "ruby"
    create :forum_thread

    assert_empty Forum::Thread::RetrieveForTrack.(track).to_a
  end

  test "has no threads from the Moderators area" do
    track = create :track, slug: "ruby"
    create :forum_thread, track: track, category: Forum::Category.find(:building_moderators)

    assert_empty Forum::Thread::RetrieveForTrack.(track).to_a
  end
end
