require "test_helper"

class Forum::AssembleNewThreadTest < ActiveSupport::TestCase
  test "has the user's categories and draft, and the tags in use" do
    user = create :user
    category = create :forum_category
    create :forum_category, :staff_only
    draft = create(:forum_draft, user:)
    create :forum_draft
    create :forum_tag, name: "ruby", threads_count: 2
    create :forum_tag, name: "go", threads_count: 5
    create :forum_tag, name: "unused"

    assert_equal({
      categories: [Forum::SerializeCategory.(category, subcategories: [])],
      tag_suggestions: %w[go ruby],
      draft: Forum::SerializeDraft.(draft)
    }, Forum::AssembleNewThread.(user))
  end

  test "has no draft if there isn't one" do
    assert_nil Forum::AssembleNewThread.(create(:user))[:draft]
  end
end
