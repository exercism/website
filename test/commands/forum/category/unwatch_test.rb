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
end
