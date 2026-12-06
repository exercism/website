require "test_helper"

class Mentor::DiscussionPostModerationTest < ActiveSupport::TestCase
  test "a reply is replying to the post before it" do
    discussion = create :mentor_discussion
    first = create :mentor_discussion_post, discussion:, author: discussion.mentor, content_markdown: "How about a hash?"
    reply = create :mentor_discussion_post, discussion:, author: discussion.student, content_markdown: "Thanks!"

    assert_equal :mentoring_post, reply.moderation_type
    assert_equal "How about a hash?", reply.moderation_replying_to
    assert_nil first.moderation_replying_to
  end
end
