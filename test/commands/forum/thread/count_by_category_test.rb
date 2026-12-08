require "test_helper"

class Forum::Thread::CountByCategoryTest < ActiveSupport::TestCase
  test "counts each top-level category with its subcategories, and all the ones the user can see" do
    parent = Forum::Category.find(:support)
    child = Forum::Category.find(:support_translation)
    other = Forum::Category.find(:off_topic)
    building = Forum::Category.find(:building)
    create :forum_thread, category: parent
    create :forum_thread, category: child
    create :forum_thread, category: other
    create :forum_thread, category: Forum::Category.find(:building_moderators)
    create :forum_thread, category: other, deleted_at: Time.current

    counts = Forum::Thread::CountByCategory.([parent, other, building], user: create(:user, roles: [:moderator]))

    assert_equal 4, counts[:all]
    assert_equal({ parent.id => 2, other.id => 1, building.id => 1 }, counts[:categories])

    assert_equal 3, Forum::Thread::CountByCategory.([parent, other], user: create(:user))[:all]
  end

  test "counts only the threads that match the mine filter" do
    user = create :user
    category = Forum::Category.find(:programming)
    create :forum_thread, category:, user: user
    create :forum_thread, category: category

    counts = Forum::Thread::CountByCategory.([category], user:, mine: %w[started])

    assert_equal 1, counts[:all]
    assert_equal({ category.id => 1 }, counts[:categories])
  end
end
