require "test_helper"

class Forum::Category::CreateDefaultsTest < ActiveSupport::TestCase
  test "makes the fixed categories in order, with the areas of Bugs and problems" do
    Forum::Category::CreateDefaults.()

    assert_equal ["Announcements and behind the scenes", "Programming", "Bugs and problems", "Building Exercism", "Off-topic",
                  "Bootcamp"],
      Forum::Category.top_level.ordered.map(&:name)
    bugs = Forum::Category.from_path("bugs-and-problems")
    assert_equal %w[translation accessibility content account other], bugs.subcategories.map(&:slug)
    assert bugs.track_specific?
    assert Forum::Category.from_path("bugs-and-problems/account").track_specific?
    assert_empty Forum::Category.from_path("building-exercism").subcategories
    assert Forum::Category.from_path("announcements-and-behind-the-scenes").moderators_only_threads?
    refute Forum::Category.from_path("off-topic").track_specific?
    assert Forum::Category.from_path("bootcamp").audience_bootcamp?
    assert Forum::Category.from_path("off-topic").audience_everyone?
  end

  test "can run again without changing the categories' ids" do
    Forum::Category::CreateDefaults.()
    ids = Forum::Category.order(:id).pluck(:id)

    Forum::Category::CreateDefaults.()

    assert_equal ids, Forum::Category.order(:id).pluck(:id)
  end
end
