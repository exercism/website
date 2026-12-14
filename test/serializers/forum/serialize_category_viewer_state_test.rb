require "test_helper"

class Forum::SerializeCategoryViewerStateTest < ActiveSupport::TestCase
  test "nil for a signed-out visitor or no category" do
    assert_nil Forum::SerializeCategoryViewerState.(Forum::Category.find(:programming), nil)
    assert_nil Forum::SerializeCategoryViewerState.(nil, create(:user))
  end

  test "whether the user watches the category" do
    user = create :user
    category = Forum::Category.find(:programming)

    assert_equal({ is_watching: false, watching_within: nil }, Forum::SerializeCategoryViewerState.(category, user))

    create(:forum_category_watch, user:, category:)
    assert_equal({ is_watching: true, watching_within: nil }, Forum::SerializeCategoryViewerState.(category, user))
  end

  test "an area says whether the user watches its parent" do
    user = create :user
    parent = Forum::Category.find(:support)
    area = Forum::Category.find(:support_translation)
    create :forum_category_watch, user:, category: parent

    assert_equal({ is_watching: false, watching_within: "Bugs, problems and questions" },
      Forum::SerializeCategoryViewerState.(area, user))
  end

  test "a filtered list is covered by a watch on any wider list, and names the widest" do
    user = create :user
    track = create :track, title: "Ruby"
    exercise = create(:practice_exercise, track:, title: "Bob")
    category = Forum::Category.find(:support_content)
    filter = Forum::CategoryWatch.filter_for(track:, exercise:)
    state = -> { Forum::SerializeCategoryViewerState.(category, user, filter:) }

    create(:forum_category_watch, user:, category:, track:, exercise:)
    create(:forum_category_watch, user:, category:, general: true)
    create(:forum_category_watch, user:, category:, track: create(:track, slug: "rust"))
    assert_equal({ is_watching: true, watching_within: nil }, state.())

    create(:forum_category_watch, user:, category:, track:)
    assert_equal({ is_watching: true, watching_within: "Bugs, problems and questions › #{category.name} › Ruby" }, state.())

    create(:forum_category_watch, user:, category: category.parent)
    assert_equal({ is_watching: true, watching_within: category.parent.name }, state.())
  end
end
