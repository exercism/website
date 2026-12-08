require "test_helper"

class Forum::Category::TypeTest < ActiveSupport::TestCase
  test "a thread stores its category's key and reads the category back" do
    thread = create :forum_thread, category: Forum::Category.find(:support_translation)

    assert_equal "support_translation",
      Forum::Thread.connection.select_value("SELECT category FROM forum_threads WHERE id = #{thread.id}")
    assert_equal Forum::Category.find(:support_translation), thread.reload.category
  end

  test "a category can be assigned and queried by its key" do
    thread = create :forum_thread, category: "programming"

    assert_equal Forum::Category.find(:programming), thread.category
    assert_equal [thread], Forum::Thread.where(category: [Forum::Category.find(:programming), "support"]).to_a
    assert_empty Forum::Thread.where(category: "support")
  end

  test "an unknown key leaves the thread without a category" do
    thread = build :forum_thread, category: "nope"

    assert_nil thread.category
    refute thread.valid?
  end
end
