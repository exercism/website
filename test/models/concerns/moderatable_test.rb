require "test_helper"

class ModeratableTest < ActiveSupport::TestCase
  def comment_by(author = create(:user), status = :none) = create(:solution_comment, author:, moderation_status: status)

  test "visibility to others follows the content state" do
    viewer = create :user

    assert_equal :visible, comment_by.moderation_visibility_for(viewer)
    assert_equal :visible, comment_by(create(:user), :approved).moderation_visibility_for(viewer)
    assert_equal :pending, comment_by(create(:user), :flagged).moderation_visibility_for(viewer)
    assert_equal :hidden, comment_by(create(:user), :checking).moderation_visibility_for(viewer)
    assert_equal :hidden, comment_by(create(:user), :rejected).moderation_visibility_for(viewer)
  end

  test "open_to_flagging? is false once a moderator has approved or rejected it" do
    %i[none checking flagged].each { |status| assert comment_by(create(:user), status).open_to_flagging? }
    %i[approved rejected].each { |status| refute comment_by(create(:user), status).open_to_flagging? }
  end

  test "awaiting_check? is true for checking and none" do
    %i[none checking].each { |status| assert comment_by(create(:user), status).awaiting_check? }
    %i[flagged approved rejected].each { |status| refute comment_by(create(:user), status).awaiting_check? }
  end

  test "the author's state wins over the content's state" do
    viewer = create :user

    assert_equal :pending, comment_by(create(:user, moderation_status: :purgatory)).moderation_visibility_for(viewer)
    assert_equal :hidden, comment_by(create(:user, moderation_status: :disabled)).moderation_visibility_for(viewer)
    assert_equal :hidden, comment_by(create(:user, moderation_status: :disabled), :approved).moderation_visibility_for(viewer)
  end

  test "authors always see their own content and moderators see everything" do
    author = create :user, moderation_status: :disabled
    comment = comment_by(author, :rejected)

    assert_equal :visible, comment.moderation_visibility_for(author)
    assert_equal :visible, comment.moderation_visibility_for(create(:user, roles: [:moderator]))
    assert_equal :hidden, comment.moderation_visibility_for(nil)
  end

  test "the visible_to scope matches the rules" do
    viewer = create :user
    author = create :user
    shown = [comment_by, comment_by(create(:user), :approved), comment_by(create(:user), :flagged),
             comment_by(create(:user, moderation_status: :purgatory)), comment_by(viewer, :rejected)]
    comment_by(create(:user), :checking)
    comment_by(create(:user), :rejected)
    comment_by(create(:user, moderation_status: :disabled))
    comment_by(author, :checking)

    assert_equal shown.map(&:id).sort, Solution::Comment.visible_to(viewer).pluck(:id).sort
    assert_equal Solution::Comment.count, Solution::Comment.visible_to(create(:user, roles: [:moderator])).count
    assert_equal shown.size - 1, Solution::Comment.visible_to(nil).count
  end

  test "mentor requests use the student as the author" do
    request = create :mentor_request, moderation_status: :flagged

    assert_equal request.student, request.moderation_author
    assert_equal :visible, request.moderation_visibility_for(request.student)
    assert_equal :pending, request.moderation_visibility_for(create(:user))
    assert_equal request.comment_markdown, request.moderation_text
  end
end
