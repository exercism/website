require "test_helper"

class Moderation::CountContentByTypeTest < ActiveSupport::TestCase
  test "counts what each user wrote, for each kind of content" do
    user = create :user
    other = create :user
    quiet = create :user
    create_list :solution_comment, 2, author: user
    create :mentor_discussion_post, author: user
    create :solution_comment, author: other
    create :solution_comment
    create :forum_post, user: other

    expected = {
      user.id => { "Mentoring post" => 1, "Solution comment" => 2, "Mentoring request" => 0, "Forum post" => 0 },
      other.id => { "Mentoring post" => 0, "Solution comment" => 1, "Mentoring request" => 0, "Forum post" => 1 },
      quiet.id => { "Mentoring post" => 0, "Solution comment" => 0, "Mentoring request" => 0, "Forum post" => 0 }
    }
    assert_equal expected, Moderation::CountContentByType.([user, other, quiet])
  end

  test "runs one query for each kind of content" do
    users = create_list :user, 3
    users.each { |user| create :solution_comment, author: user }

    assert_queries_count(Moderation::CONTENT_TYPES.size) { Moderation::CountContentByType.(users) }
  end
end
