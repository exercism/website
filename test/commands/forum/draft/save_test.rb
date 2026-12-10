require "test_helper"

class Forum::Draft::SaveTest < ActiveSupport::TestCase
  test "creates and replaces a draft" do
    user = create :user
    category = Forum::Category.find(:programming)

    Forum::Draft::Save.(user, "new-thread",
      { title: "Draft", category_id: category.id, track_slug: "ruby", exercise_slug: "bob", content_markdown: "Hi" })
    draft = Forum::Draft::Save.(user, "new-thread", { content_markdown: "Hello" })

    assert_equal 1, Forum::Draft.count
    assert_equal "Hello", draft.content_markdown
    assert_nil draft.title
    assert_nil draft.track_slug
    assert_nil draft.exercise_slug
  end

  test "ignores unknown categories" do
    draft = Forum::Draft::Save.(create(:user), "new-thread", { category_id: "nope", content_markdown: "Hi" })

    assert_nil draft.category
  end

  test "keeps only a user's most recently saved drafts" do
    user = create :user
    other = create :forum_draft, key: "reply-1"
    oldest = create :forum_draft, user:, key: "reply-1", updated_at: 2.days.ago
    kept = (2..Forum::Draft::MAX_PER_USER).map { |id| create :forum_draft, user:, key: "reply-#{id}", updated_at: 1.day.ago }

    newest = Forum::Draft::Save.(user, "new-thread", { content_markdown: "Hi" })

    assert_equal [*kept, newest, other].map(&:id).sort, Forum::Draft.pluck(:id).sort
    refute Forum::Draft.exists?(oldest.id)
  end
end
