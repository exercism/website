require "test_helper"

class Moderation::CountContentByTypeTest < ActiveSupport::TestCase
  test "counts what the user wrote, for each kind of content" do
    user = create :user
    create_list :solution_comment, 2, author: user
    create :mentor_discussion_post, author: user
    create :solution_comment

    expected = { "Mentoring post" => 1, "Solution comment" => 2, "Mentoring request" => 0 }
    assert_equal expected, Moderation::CountContentByType.(user)
  end
end
