require "test_helper"

class Forum::SerializeCategoryViewerStateTest < ActiveSupport::TestCase
  test "nil for a signed-out visitor or no category" do
    assert_nil Forum::SerializeCategoryViewerState.(create(:forum_category), nil)
    assert_nil Forum::SerializeCategoryViewerState.(nil, create(:user))
  end

  test "whether the user watches the category" do
    user = create :user
    category = create :forum_category

    assert_equal({ is_watching: false, is_watching_parent: false }, Forum::SerializeCategoryViewerState.(category, user))

    create(:forum_category_watch, user:, category:)
    assert_equal({ is_watching: true, is_watching_parent: false }, Forum::SerializeCategoryViewerState.(category, user))
  end

  test "an area says whether the user watches its parent" do
    user = create :user
    parent = create :forum_category
    area = create :forum_category, parent: parent
    create :forum_category_watch, user:, category: parent

    assert_equal({ is_watching: false, is_watching_parent: true }, Forum::SerializeCategoryViewerState.(area, user))
  end
end
