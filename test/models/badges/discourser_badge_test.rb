require "test_helper"

class Badges::DiscourserBadgeTest < ActiveSupport::TestCase
  test "attributes" do
    badge = create :discourser_badge
    assert_equal "Discourser", badge.name
    assert_equal :common, badge.rarity
    assert_equal :discourser, badge.icon
    assert_equal "Joined Exercism's forum", badge.description
    refute badge.send_email_on_acquisition?
    assert_nil badge.notification_key
  end

  test "award_to? once others can see a post by the user" do
    badge = create :discourser_badge
    user = create :user
    refute badge.award_to?(user)

    post = create :forum_post, user:, moderation_status: :unchecked_presume_unsafe
    refute badge.award_to?(user)

    post.update_column(:moderation_status, :checked)
    assert badge.award_to?(user)
  end

  test "award_to? not for posts held back from others" do
    badge = create :discourser_badge

    %i[unclassified unchecked_presume_unsafe flagged rejected].each do |moderation_status|
      user = create :user
      create(:forum_post, user:, moderation_status:)
      refute badge.award_to?(user), moderation_status
    end

    purgatory = create :user, moderation_status: :purgatory
    create :forum_post, user: purgatory
    refute badge.award_to?(purgatory)

    deleted = create :user
    create :forum_post, user: deleted, deleted_at: Time.current
    refute badge.award_to?(deleted)
  end

  test "worth_queuing? for a post others can see, until the user has the badge" do
    badge = create :discourser_badge
    post = create :forum_post
    assert Badges::DiscourserBadge.worth_queuing?(post:)

    refute Badges::DiscourserBadge.worth_queuing?(post: create(:forum_post, moderation_status: :unchecked_presume_unsafe))

    create(:user_acquired_badge, user: post.user, badge:)
    refute Badges::DiscourserBadge.worth_queuing?(post: post.reload)
  end
end
