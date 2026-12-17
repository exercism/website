require "test_helper"

class ModeratableTest < ActiveSupport::TestCase
  def comment_by(author = create(:user), status = :skipped) = create(:solution_comment, author:, moderation_status: status)

  test "visibility to others follows the content state" do
    viewer = create :user

    assert_equal :visible, comment_by.moderation_visibility_for(viewer)
    assert_equal :visible, comment_by(create(:user), :approved).moderation_visibility_for(viewer)
    assert_equal :pending, comment_by(create(:user), :flagged).moderation_visibility_for(viewer)
    assert_equal :visible, comment_by(create(:user), :checked).moderation_visibility_for(viewer)
    assert_equal :visible, comment_by(create(:user), :unchecked_presume_safe).moderation_visibility_for(viewer)
    assert_equal :hidden, comment_by(create(:user), :unchecked_presume_unsafe).moderation_visibility_for(viewer)
    assert_equal :hidden, comment_by(create(:user), :unclassified).moderation_visibility_for(viewer)
    assert_equal :hidden, comment_by(create(:user), :rejected).moderation_visibility_for(viewer)
    assert_equal :hidden, comment_by(create(:user), :author_disabled).moderation_visibility_for(viewer)
  end

  test "open_to_flagging? is false once a moderator has approved or rejected it" do
    %i[skipped unclassified unchecked_presume_unsafe unchecked_presume_safe checked flagged].each do |status|
      assert comment_by(create(:user), status).open_to_flagging?
    end
    %i[approved rejected].each { |status| refute comment_by(create(:user), status).open_to_flagging? }
  end

  test "awaiting_check? is true for the two unchecked states only" do
    %i[unchecked_presume_unsafe unchecked_presume_safe].each { |status| assert comment_by(create(:user), status).awaiting_check? }
    %i[skipped unclassified checked flagged approved rejected author_disabled].each do |status|
      refute comment_by(create(:user), status).awaiting_check?
    end
  end

  test "an author in purgatory wins over the content's state" do
    viewer = create :user

    assert_equal :pending, comment_by(create(:user, moderation_status: :purgatory)).moderation_visibility_for(viewer)
    assert_equal :pending, comment_by(create(:user, moderation_status: :purgatory), :approved).moderation_visibility_for(viewer)
  end

  test "authors always see their own content and moderators see everything" do
    author = create :user
    comment = comment_by(author, :rejected)

    assert_equal :visible, comment.moderation_visibility_for(author)
    assert_equal :visible, comment.moderation_visibility_for(create(:user, roles: [:moderator]))
    assert_equal :hidden, comment.moderation_visibility_for(nil)
  end

  test "the visible_to scope matches the rules" do
    viewer = create :user
    author = create :user
    shown = [comment_by, comment_by(create(:user), :approved), comment_by(create(:user), :flagged),
             comment_by(create(:user), :checked), comment_by(create(:user), :unchecked_presume_safe),
             comment_by(create(:user, moderation_status: :purgatory)), comment_by(viewer, :rejected)]
    comment_by(create(:user), :unchecked_presume_unsafe)
    comment_by(create(:user), :rejected)
    comment_by(create(:user), :author_disabled)
    comment_by(author, :unchecked_presume_unsafe)

    assert_equal_arrays shown.map(&:id), Solution::Comment.visible_to(viewer).pluck(:id)
    assert_equal Solution::Comment.count, Solution::Comment.visible_to(create(:user, roles: [:moderator])).count
    assert_equal shown.size - 1, Solution::Comment.visible_to(nil).count
  end

  test "notifications are held for unsafe, flagged or purgatory content only" do
    assert comment_by(create(:user), :unchecked_presume_unsafe).holds_notifications?
    assert comment_by(create(:user), :flagged).holds_notifications?
    assert comment_by(create(:user, moderation_status: :purgatory)).holds_notifications?
    assert comment_by(create(:user), :unclassified).holds_notifications?
    assert comment_by(create(:user), :author_disabled).holds_notifications?
    refute comment_by(create(:user), :unchecked_presume_safe).holds_notifications?
    refute comment_by(create(:user), :checked).holds_notifications?
  end

  test "mentor requests use the student as the author" do
    request = create :mentor_request, moderation_status: :flagged

    assert_equal request.student, request.moderation_author
    assert_equal :visible, request.moderation_visibility_for(request.student)
    assert_equal :pending, request.moderation_visibility_for(create(:user))
    assert_equal request.comment_markdown, request.moderation_text
  end
end
