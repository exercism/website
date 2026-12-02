require "test_helper"

class Forum::Thread::RetrieveForTrackTest < ActiveSupport::TestCase
  test "lists the latest public threads in the track's category" do
    track = create :track, slug: "ruby"
    category = create :forum_category, slug: "ruby", parent: create(:forum_category, slug: "programming")
    old = create :forum_thread, category:, last_posted_at: 2.days.ago
    recent = create :forum_thread, category:, last_posted_at: 1.hour.ago
    create :forum_thread
    create :forum_thread, category:, deleted_at: Time.current

    assert_equal [recent, old], Forum::Thread::RetrieveForTrack.(track).to_a
  end

  test "limits the threads to the count" do
    track = create :track, slug: "ruby"
    category = create :forum_category, slug: "ruby", parent: create(:forum_category, slug: "programming")
    3.times { |i| create :forum_thread, category:, last_posted_at: i.hours.ago }

    assert_equal 2, Forum::Thread::RetrieveForTrack.(track, count: 2).to_a.size
  end

  test "has no threads if the track has no category" do
    track = create :track, slug: "ruby"
    create :forum_thread

    assert_empty Forum::Thread::RetrieveForTrack.(track).to_a
  end

  test "has no threads if the category is staff-only" do
    track = create :track, slug: "ruby"
    parent = create :forum_category, slug: "programming", staff_only: true
    category = create :forum_category, slug: "ruby", parent: parent
    create(:forum_thread, category:)

    assert_empty Forum::Thread::RetrieveForTrack.(track).to_a
  end
end
