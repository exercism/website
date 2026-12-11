require "test_helper"

class Moderation::ApprovePostTest < ActiveSupport::TestCase
  setup do
    create :user, :system
    @moderator = create :user, roles: [:moderator]
    @post = create :mentor_discussion_post, author: create(:user, roles: [])
    Moderation::Flag.(@post.content_markdown, @post.author, jev_flagged, record: @post)
  end

  test "approving dismisses the items, logs the action and releases an author whose only flagged post it was" do
    notification = create :mentor_replied_to_discussion_notification, user: @post.discussion.student,
      params: { discussion_post: @post }
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    Moderation::ApprovePost.(@post, @moderator, reason: "Fine")
    perform_notification_activations

    assert @post.reload.moderation_approved?
    item = ModerationItem.where(subject: @post).first
    assert_equal ["dismissed", @moderator], [item.state, item.resolved_by]
    assert ModerationAction.exists?(actor: @moderator, action: "content_approved", subject: @post, reason: "Fine")
    assert @post.author.reload.moderation_none?
    assert notification.reload.unread?
  end

  test "approving keeps the author in purgatory and notifications held when something else is flagged" do
    notification = create :mentor_replied_to_discussion_notification, user: @post.discussion.student,
      params: { discussion_post: @post }
    User::Notification::Activate.(notification)
    other_post = create :mentor_discussion_post, author: @post.author
    Moderation::Flag.(other_post.content_markdown, @post.author, jev_flagged, record: other_post)

    Moderation::ApprovePost.(@post, @moderator)

    assert @post.author.reload.in_purgatory?
    assert notification.reload.pending?
  end
end
