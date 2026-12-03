require "test_helper"

class Moderation::RetrieveRecentContentTest < ActiveSupport::TestCase
  test "returns the latest things each user wrote, across every kind of content" do
    user = create :user
    other = create :user
    quiet = create :user
    oldest = create :solution_comment, author: user, created_at: 3.days.ago
    middle = create :mentor_discussion_post, author: user, created_at: 2.days.ago
    newest = create :solution_comment, author: user, created_at: 1.day.ago
    request = create :mentor_request, student: other
    create :solution_comment

    users = [user, other, quiet]
    assert_equal({ user.id => [newest, middle, oldest], other.id => [request], quiet.id => [] },
      Moderation::RetrieveRecentContent.(users))
    assert_equal [newest, middle], Moderation::RetrieveRecentContent.(users, limit: 2).fetch(user.id)
  end

  test "runs one query for each kind of content" do
    users = create_list :user, 3
    users.each { |user| create_list :solution_comment, 2, author: user }

    assert_queries_count(Moderation::CONTENT_TYPES.size) { Moderation::RetrieveRecentContent.(users) }
  end
end
