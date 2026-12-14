require "test_helper"

class Forum::Category::WatchTest < ActiveSupport::TestCase
  test "starts a watch" do
    user = create :user
    category = Forum::Category.find(:programming)

    Forum::Category::Watch.(category, user)

    assert Forum::CategoryWatch.exists?(user:, category:)
  end

  test "watching again keeps one row" do
    watch = create :forum_category_watch

    Forum::Category::Watch.(watch.category, watch.user)

    assert_equal 1, Forum::CategoryWatch.count
  end

  test "a watch on a track's list is separate from the whole category's" do
    user = create :user
    track = create :track
    category = Forum::Category.find(:programming)

    2.times { Forum::Category::Watch.(category, user) }
    2.times { Forum::Category::Watch.(category, user, filter: { track_id: track.id }) }
    2.times { Forum::Category::Watch.(category, user, filter: { general: true }) }

    assert_equal [{}, { track_id: track.id }, { general: true }], Forum::CategoryWatch.order(:id).map(&:filter)
  end
end
