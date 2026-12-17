require "test_helper"

class Moderation::ApproveUserTest < ActiveSupport::TestCase
  setup do
    @system_user = create :user, :system
    @moderator = create :user, roles: [:moderator]
  end

  test "approves the user, their flagged content and their open items" do
    user = create :user, roles: []
    flagged = create :solution_comment, author: user
    fine = create :solution_comment, author: user
    Moderation::Flag.(flagged.content_markdown, user, jev_flagged, record: flagged)
    assert user.reload.in_purgatory?
    notification = create :mentor_replied_to_discussion_notification, user: create(:user),
      params: { discussion_post: create(:mentor_discussion_post, author: user) }
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    Moderation::ApproveUser.(user, @moderator, reason: "Genuine")

    assert user.reload.moderation_approved?
    assert flagged.reload.moderation_approved?
    assert fine.reload.moderation_skipped?
    assert_empty ModerationItem.open_items.where(user:)
    assert_equal %w[approved resolved], [ModerationItem.where(user:).last.resolution, ModerationItem.where(user:).last.state]
    assert_includes ModerationAction.pluck(:action), "approved"
    assert_includes ModerationAction.pluck(:action), "content_approved"
  end

  test "only the actor and iHiD rules protect users when disabling" do
    user = create :user, roles: []

    assert_raises(User::CannotBeRestrictedError) { Moderation::UpdateUserStatus.(@moderator, :disabled, @moderator) }
    assert_raises(User::CannotBeRestrictedError) { Moderation::UpdateUserStatus.(@system_user, :disabled, @moderator) }
    assert_raises(User::CannotBeRestrictedError) { Moderation::UpdateUserStatus.(create(:user, id: User::IHID_USER_ID), :disabled, @moderator) }
    assert user.reload.moderation_none?
  end

  test "disabling resolves open items and hides their content from others" do
    user = create :user, roles: []
    comment = create :solution_comment, author: user
    Moderation::Flag.(comment.content_markdown, user, jev_flagged, record: comment)

    Moderation::UpdateUserStatus.(user, :disabled, @moderator, reason: "Spam")

    assert user.reload.disabled?
    assert_equal %w[resolved disabled], [ModerationItem.where(user:).last.state, ModerationItem.where(user:).last.resolution]
    assert comment.reload.moderation_author_disabled?
    assert_equal "flagged", Solution::Comment.moderation_statuses.key(comment.moderation_status_before_author_disabled)
    refute comment.visible_to?(create(:user))
    assert comment.visible_to?(user)
  end

  test "reversing a disabled or approved user sets them back to none" do
    user = create :user, moderation_status: :disabled

    Moderation::UpdateUserStatus.(user, :none, @moderator)

    assert user.reload.moderation_none?
    assert_equal "none", ModerationAction.last.action
  end
end
