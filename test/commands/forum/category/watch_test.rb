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
end
