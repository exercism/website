require "test_helper"

class Moderation::RetrieveRecentContentTest < ActiveSupport::TestCase
  test "returns the latest things the user wrote, across every kind of content" do
    user = create :user
    oldest = create :solution_comment, author: user, created_at: 3.days.ago
    middle = create :mentor_discussion_post, author: user, created_at: 2.days.ago
    newest = create :solution_comment, author: user, created_at: 1.day.ago
    create :solution_comment

    assert_equal [newest, middle, oldest], Moderation::RetrieveRecentContent.(user)
    assert_equal [newest, middle], Moderation::RetrieveRecentContent.(user, limit: 2)
  end
end
