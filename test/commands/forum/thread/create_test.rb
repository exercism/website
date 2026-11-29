require "test_helper"

class Forum::Thread::CreateTest < ActiveSupport::TestCase
  test "creates the thread, its opening post and its tags" do
    user = create :user
    category = create :forum_category
    create :forum_draft, user:, key: "new-thread"

    thread = Forum::Thread::Create.(user, category, "My first thread", "Hello *all*", tag_names: %w[Ruby help ruby])

    assert_equal "My first thread", thread.title
    assert_equal "my-first-thread", thread.slug
    assert_equal user, thread.last_post_user
    assert_equal 1, thread.posts_count
    assert_equal 1, thread.first_post.number
    assert_equal "<p>Hello <em>all</em></p>\n", thread.first_post.content_html
    assert_equal %w[help ruby], thread.tags.map(&:name)
    assert_equal 1, category.reload.threads_count
    assert_equal 1, Forum::Tag.find_by(name: "ruby").threads_count
    refute Forum::Draft.exists?(user:, key: "new-thread")
    assert_equal 1, Forum::ThreadReading.find_by(user:, thread:).last_read_post_number
  end

  test "reuses existing tags" do
    tag = create :forum_tag, name: "ruby"

    thread = Forum::Thread::Create.(create(:user), create(:forum_category), "Another thread", "Hello", tag_names: ["ruby"])

    assert_equal [tag], thread.tags.to_a
  end

  test "creates nothing if the post is invalid" do
    assert_raises ActiveRecord::RecordInvalid do
      Forum::Thread::Create.(create(:user), create(:forum_category), "A valid title", "")
    end

    assert_equal 0, Forum::Thread.count
  end
end
