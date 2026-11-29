require "test_helper"

class Forum::Draft::SaveTest < ActiveSupport::TestCase
  test "creates and replaces a draft" do
    user = create :user
    category = create :forum_category

    Forum::Draft::Save.(user, "new-thread", { title: "Draft", category_id: category.id, tag_names: ["ruby"], content_markdown: "Hi" })
    draft = Forum::Draft::Save.(user, "new-thread", { content_markdown: "Hello" })

    assert_equal 1, Forum::Draft.count
    assert_equal "Hello", draft.content_markdown
    assert_nil draft.title
    assert_empty draft.tag_names
  end

  test "ignores unknown categories" do
    draft = Forum::Draft::Save.(create(:user), "new-thread", { category_id: 0, content_markdown: "Hi" })

    assert_nil draft.category_id
  end
end
