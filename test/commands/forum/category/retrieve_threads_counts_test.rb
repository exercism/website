require "test_helper"

class Forum::Category::RetrieveThreadsCountsTest < ActiveSupport::TestCase
  test "counts each category's own listed threads" do
    create :forum_thread, category: Forum::Category.find(:support)
    create :forum_thread, category: Forum::Category.find(:support_translation)
    create(:forum_thread, category: Forum::Category.find(:support)).update_column(:visible, false)

    assert_equal({ "support" => 1, "support_translation" => 1 }, Forum::Category::RetrieveThreadsCounts.())
  end
end
