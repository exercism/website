require "test_helper"

# What each moderated model tells the check about itself: its type, its thread and what it replies to.
class ModeratableContextTest < ActiveSupport::TestCase
  test "a mentoring post is in its exercise's mentoring thread" do
    post = create :mentor_discussion_post
    discussion = post.discussion

    assert_equal :mentoring_post, post.moderation_type
    assert_equal "Mentoring on #{discussion.track_title}: #{discussion.exercise_title}", post.moderation_thread_title
  end

  test "a mentoring request is in its exercise's mentoring thread and replies to nothing" do
    request = create :mentor_request

    assert_equal :mentoring_request, request.moderation_type
    assert_equal "Mentoring on #{request.track_title}: #{request.exercise_title}", request.moderation_thread_title
    assert_nil request.moderation_replying_to
  end

  test "a solution comment is in the thread of the solution it comments on" do
    comment = create :solution_comment
    solution = comment.solution

    assert_equal :solution_comment, comment.moderation_type
    assert_equal "#{solution.user.handle}'s solution to #{solution.track.title}: #{solution.exercise.title}",
      comment.moderation_thread_title
    assert_nil comment.moderation_replying_to
  end
end
