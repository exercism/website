require 'test_helper'

class SerializeMentorDiscussionPostTest < ActiveSupport::TestCase
  test "serializes posts for author" do
    author = create :user, handle: "author"
    iteration = create :iteration, idx: 1
    discussion_post = create(:mentor_discussion_post,
      author:,
      iteration:,
      content_markdown: "Hello",
      updated_at: Time.utc(2016, 12, 25))

    expected = {
      uuid: discussion_post.uuid,
      author_handle: "author",
      author_flair: author.flair,
      author_avatar_url: author.avatar_url,
      by_student: false,
      content_markdown: "Hello",
      content_html: "<p>Hello</p>\n",
      updated_at: Time.utc(2016, 12, 25).iso8601,
      iteration_idx: 1,
      links: {
        edit: Exercism::Routes.api_mentoring_discussion_post_url(discussion_post.discussion, discussion_post),
        delete: Exercism::Routes.api_mentoring_discussion_post_url(discussion_post.discussion, discussion_post)
      }
    }
    assert_equal expected, SerializeMentorDiscussionPost.(discussion_post, author)
  end

  test "serializes posts for non-author" do
    user = create :user
    author = create :user, handle: "author"
    discussion = create :mentor_discussion, mentor: author
    iteration = create :iteration, idx: 1
    discussion_post = create(:mentor_discussion_post,
      discussion:,
      iteration:,
      content_markdown: "Hello",
      updated_at: Time.utc(2016, 12, 25))

    expected = {
      uuid: discussion_post.uuid,
      author_handle: "author",
      author_flair: author.flair,
      author_avatar_url: author.avatar_url,
      by_student: false,
      content_markdown: "Hello",
      content_html: "<p>Hello</p>\n",
      updated_at: Time.utc(2016, 12, 25).iso8601,
      iteration_idx: 1,
      links: {}
    }
    assert_equal expected, SerializeMentorDiscussionPost.(discussion_post, user)
  end

  test "shows a flagged post as pending to others and in full to its author" do
    author = create :user
    post = create :mentor_discussion_post, author:, content_markdown: "Secret", moderation_status: :flagged

    assert_equal "", SerializeMentorDiscussionPost.(post, create(:user))[:content_markdown]
    assert_equal Moderatable::PENDING_HTML, SerializeMentorDiscussionPost.(post, create(:user))[:content_html]
    assert_equal "Secret", SerializeMentorDiscussionPost.(post, author)[:content_markdown]
  end

  test "shows a post by a user in purgatory as pending" do
    post = create :mentor_discussion_post, author: create(:user, moderation_status: :purgatory)

    assert_equal Moderatable::PENDING_HTML, SerializeMentorDiscussionPost.(post, create(:user))[:content_html]
  end

  test "shows a student's pending request text as pending to the mentor" do
    request = create :mentor_request, moderation_status: :flagged
    create :iteration, solution: request.solution

    comment = Mentor::RequestComment.from(request)

    assert_equal Moderatable::PENDING_HTML, SerializeMentorDiscussionPost.(comment, create(:user))[:content_html]
    assert_equal request.comment_html, SerializeMentorDiscussionPost.(comment, request.student)[:content_html]
  end
end
