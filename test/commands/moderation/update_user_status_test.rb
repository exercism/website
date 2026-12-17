require "test_helper"

class Moderation::UpdateUserStatusTest < ActiveSupport::TestCase
  include ActionCable::TestHelper

  test "disables a user and records the action with its reason" do
    freeze_time do
      user = create :user
      actor = create :user

      Moderation::UpdateUserStatus.(user, :disabled, actor, reason: "Card testing")

      user.reload
      assert user.disabled?
      action = ModerationAction.last
      assert_equal [actor, user, "disabled", "Card testing"], [action.actor, action.user, action.action, action.reason]
    end
  end

  test "the system user puts a user in purgatory" do
    user = create :user
    system_user = create :user, :system

    Moderation::UpdateUserStatus.(user, :purgatory, system_user, reason: "Spam")

    assert user.reload.in_purgatory?
  end

  test "moderators cannot put a user in purgatory" do
    user = create :user

    assert_raises(User::CannotBeRestrictedError) { Moderation::UpdateUserStatus.(user, :purgatory, create(:user, roles: [:moderator])) }

    assert user.reload.moderation_none?
    assert_equal 0, ModerationAction.count
  end

  test "purgatory never applies to approved or disabled users" do
    system_user = create :user, :system
    approved = create :user, moderation_status: :approved
    disabled = create :user, moderation_status: :disabled

    [approved, disabled].each { |user| Moderation::UpdateUserStatus.(user, :purgatory, system_user) }

    assert approved.reload.moderation_approved?
    assert disabled.reload.disabled?
    assert_equal 0, ModerationAction.count
  end

  test "approves a user" do
    user = create :user, moderation_status: :purgatory

    Moderation::UpdateUserStatus.(user, :approved, create(:user), reason: "Known person")

    assert user.reload.moderation_approved?
    assert_equal "approved", ModerationAction.last.action
  end

  test "reverses a status back to none" do
    user = create :user, moderation_status: :disabled

    Moderation::UpdateUserStatus.(user, :none, create(:user))

    user.reload
    assert user.moderation_none?
    assert_equal "none", ModerationAction.last.action
  end

  test "writes nothing when the status is unchanged" do
    user = create :user, moderation_status: :disabled

    Moderation::UpdateUserStatus.(user, :disabled, create(:user))

    assert_equal 0, ModerationAction.count
  end

  test "refuses to disable or put in purgatory iHiD, the system user and the actor" do
    actor = create :user
    ihid = create :user, id: User::IHID_USER_ID
    system_user = create :user, :system

    [ihid, system_user, actor].each do |user|
      assert_raises(User::CannotBeRestrictedError) { Moderation::UpdateUserStatus.(user, :disabled, actor) }
    end
    assert_raises(User::CannotBeRestrictedError) { Moderation::UpdateUserStatus.(ihid, :purgatory, system_user) }
    assert_equal 0, ModerationAction.count
    assert ihid.reload.moderation_none?
  end

  test "rejects an unknown status" do
    assert_raises(ArgumentError) { Moderation::UpdateUserStatus.(create(:user), :banned, create(:user)) }
  end

  test "releases the notifications held while the user was in purgatory when they are approved" do
    create :user, :system
    author = create :user, moderation_status: :purgatory
    post = create(:mentor_discussion_post, author:)
    other_post = create :mentor_discussion_post, author: create(:user, moderation_status: :purgatory)
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }
    other_notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: other_post }
    [notification, other_notification].each { |n| User::Notification::Activate.(n) }

    Moderation::UpdateUserStatus.(author, :approved, create(:user))
    perform_notification_activations

    assert notification.reload.unread?
    assert other_notification.reload.pending?
  end

  test "holds notifications when the user enters purgatory or is disabled, and releases them when they leave both" do
    create :user, :system
    [
      [%i[none purgatory], :pending],
      [%i[none disabled], :pending],
      [%i[approved disabled], :pending],
      [%i[purgatory disabled], :pending],
      [%i[purgatory none], :unread],
      [%i[purgatory approved], :unread],
      [%i[disabled none], :unread],
      [%i[disabled approved], :unread]
    ].each do |(from, to), expected|
      author = create :user, moderation_status: from
      notification = create :mentor_replied_to_discussion_notification,
        params: { discussion_post: create(:mentor_discussion_post, author:) }
      notification.update_column(:status, from.in?(%i[purgatory disabled]) ? :pending : :unread)
      actor = to == :purgatory ? User.system_user : create(:user)

      Moderation::UpdateUserStatus.(author, to, actor)
      perform_notification_activations

      assert_equal expected, notification.reload.status, "#{from} to #{to}"
    end
  end

  test "a user who goes from purgatory to disabled to enabled gets their notifications released" do
    create :user, :system
    author = create :user
    notification = create :mentor_replied_to_discussion_notification,
      params: { discussion_post: create(:mentor_discussion_post, author:) }
    User::Notification::Activate.(notification)

    Moderation::UpdateUserStatus.(author, :purgatory, User.system_user)
    assert notification.reload.pending?
    Moderation::UpdateUserStatus.(author, :disabled, create(:user))
    assert notification.reload.pending?
    Moderation::UpdateUserStatus.(author, :none, create(:user))
    perform_notification_activations

    assert notification.reload.unread?
  end

  test "holds the items about a user's posts while they are disabled, and reopens them if they are enabled again" do
    create :user, :system
    user = create :user
    comment = create :solution_comment, author: user
    post_item = Moderation::CreateReviewItem.(comment, user, jev_flagged, record: comment)

    Moderation::UpdateUserStatus.(user, :disabled, create(:user))
    assert_equal "author_disabled", post_item.reload.state

    Moderation::UpdateUserStatus.(user, :none, create(:user))
    assert_equal "open", post_item.reload.state
  end

  test "approving a user leaves the items about their posts open" do
    create :user, :system
    user = create :user
    comment = create :solution_comment, author: user
    post_item = Moderation::CreateReviewItem.(comment, user, jev_flagged, record: comment)

    Moderation::UpdateUserStatus.(user, :approved, create(:user))

    assert_equal "open", post_item.reload.state
  end

  test "an item about a disabled user's post starts held" do
    user = create :user, moderation_status: :disabled
    comment = create :solution_comment, author: user

    item = Moderation::CreateReviewItem.(comment, user, jev_flagged, record: comment)

    assert_equal "author_disabled", item.state
  end

  test "closes the open items when a moderator approves or disables, but not when reversing" do
    create :user, :system
    { approved: "approved", disabled: "disabled", none: nil }.each do |status, resolution|
      user = create :user
      item = Moderation::CreateReviewItem.(user, user, jev_flagged)

      Moderation::UpdateUserStatus.(user, status, create(:user))

      assert_equal(resolution ? "resolved" : "open", item.reload.state)
      if resolution.nil?
        assert_nil item.resolution
      else
        assert_equal resolution, item.resolution
      end
    end
  end

  test "writes the status without changing updated_at" do
    user = create :user
    updated_at = user.reload.updated_at

    travel_to(1.hour.from_now) { Moderation::UpdateUserStatus.(user, :approved, create(:user)) }

    assert_equal updated_at, user.reload.updated_at
  end

  test "tells the moderation pages when a user's status changes" do
    user = create :user
    moderator = create :user, roles: [:moderator]

    assert_broadcasts(ModeratorsChannel::STREAM, 1) { Moderation::UpdateUserStatus.(user, :disabled, moderator) }
    assert_broadcasts(ModeratorsChannel::STREAM, 1) { Moderation::UpdateUserStatus.(user, :none, moderator) }
    assert_no_broadcasts(ModeratorsChannel::STREAM) { Moderation::UpdateUserStatus.(user, :none, moderator) }
  end

  test "disabling hides everything the user wrote, and enabling them gives each record its status back" do
    user = create :user
    other = create :solution_comment, moderation_status: :checked
    records = {
      flagged: create(:solution_comment, author: user, moderation_status: :flagged),
      checked: create(:mentor_discussion_post, author: user, moderation_status: :checked),
      unchecked_presume_unsafe: create(:mentor_request, student: user, moderation_status: :unchecked_presume_unsafe),
      skipped: create(:forum_post, user:, moderation_status: :skipped)
    }

    Moderation::UpdateUserStatus.(user, :disabled, create(:user))

    records.each_value { |record| assert record.reload.moderation_author_disabled? }
    assert other.reload.moderation_checked?

    Moderation::UpdateUserStatus.(user, :none, create(:user))

    records.each do |status, record|
      assert_equal [status.to_s, nil], [record.reload.moderation_status, record.moderation_status_before_author_disabled]
    end
  end

  test "HideContentByAuthor leaves what is already hidden alone, so it can run again" do
    user = create :user
    comment = create :solution_comment, author: user, moderation_status: :flagged

    2.times { Moderation::HideContentByAuthor.(user) }

    assert comment.reload.moderation_author_disabled?
    assert_equal "flagged", Solution::Comment.moderation_statuses.key(comment.moderation_status_before_author_disabled)
  end

  test "disabling a user works out the counts of the forum threads they posted in again" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    user = create :user
    create(:forum_post, thread:, user:)

    assert_enqueued_with(job: MandateJob, args: [Forum::Thread::UpdateCounts.name, thread]) do
      Moderation::UpdateUserStatus.(user, :disabled, create(:user))
    end
  end
end
