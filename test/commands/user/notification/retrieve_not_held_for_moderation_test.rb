require "test_helper"

class User::Notification::RetrieveNotHeldForModerationTest < ActiveSupport::TestCase
  test "keeps the notifications that held_for_moderation? would not hold" do
    user = create :user
    purgatory_author = create :user, moderation_status: :purgatory
    notifications = {
      flagged: create(:mentor_discussion_post, moderation_status: :flagged),
      rejected: create(:mentor_discussion_post, moderation_status: :rejected),
      unclassified: create(:mentor_discussion_post, moderation_status: :unclassified),
      purgatory: create(:mentor_discussion_post, author: purgatory_author),
      approved: create(:mentor_discussion_post, moderation_status: :approved),
      checked: create(:mentor_discussion_post, moderation_status: :checked)
    }.transform_values do |post|
      create :mentor_replied_to_discussion_notification, user:, params: { discussion_post: post }
    end
    unmoderated = create(:notification, user:)

    held = notifications.values_at(:flagged, :rejected, :unclassified, :purgatory)
    not_held = notifications.values_at(:approved, :checked) + [unmoderated]
    assert(held.all?(&:held_for_moderation?))
    refute(not_held.any?(&:held_for_moderation?))
    assert_equal not_held.sort_by(&:id),
      User::Notification::RetrieveNotHeldForModeration.(user.notifications).order(:id).to_a
  end

  test "keeps an unread notification about held content" do
    user = create :user
    unread = create :mentor_replied_to_discussion_notification, status: :unread, user:,
      params: { discussion_post: create(:mentor_discussion_post, moderation_status: :flagged) }
    create :mentor_replied_to_discussion_notification, status: :pending, user:,
      params: { discussion_post: create(:mentor_discussion_post, moderation_status: :flagged) }

    assert_equal [unread], User::Notification::RetrieveNotHeldForModeration.(user.notifications).to_a
  end

  test "keeps a notification about other content that has the same id as held content" do
    user = create :user
    post = create :mentor_discussion_post, moderation_status: :flagged
    comment = create :solution_comment, moderation_status: :checked
    comment.update_column(:id, post.id)
    notification = create(:notification, user:)
    notification.update_columns(moderated_content_type: comment.class.polymorphic_name, moderated_content_id: comment.id)

    assert_equal [notification], User::Notification::RetrieveNotHeldForModeration.(user.notifications).to_a
  end
end
