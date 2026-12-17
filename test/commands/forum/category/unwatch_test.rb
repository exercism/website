require "test_helper"

class Forum::Category::UnwatchTest < ActiveSupport::TestCase
  test "removes the watch" do
    watch = create :forum_category_watch
    other = create :forum_category_watch, category: watch.category

    Forum::Category::Unwatch.(watch.category, watch.user)

    assert_equal [other], Forum::CategoryWatch.all.to_a
  end

  test "does nothing for a category the user doesn't watch" do
    Forum::Category::Unwatch.(Forum::Category.find(:off_topic), create(:user))

    refute Forum::CategoryWatch.exists?
  end

  test "removes only the watch on the same list" do
    user = create :user
    track = create :track
    whole = create(:forum_category_watch, user:)
    filtered = create(:forum_category_watch, user:, track:)

    Forum::Category::Unwatch.(whole.category, user)
    assert_equal [filtered], Forum::CategoryWatch.all.to_a

    Forum::Category::Unwatch.(whole.category, user, filter: filtered.filter)
    refute Forum::CategoryWatch.exists?
  end
end
