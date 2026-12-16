require "test_helper"

class Forum::SerializePostTest < ActiveSupport::TestCase
  test "serializes a post" do
    freeze_time do
      thread = create :forum_thread
      first = create :forum_post, thread: thread
      user = create :user, handle: "bob"
      post = create :forum_post, thread:, user:, reply_to_post: first, content_markdown: "Thanks *a lot*", likes_count: 4
      thread.update!(resolution_post: post)

      expected = {
        id: post.id,
        thread_id: thread.id,
        number: 2,
        author: { handle: "bob", avatar_url: user.avatar_url, flairs: [], reputation: 0, profile_url: nil },
        reply_to_post_number: 1,
        content_markdown: "Thanks *a lot*",
        content_html: "<p>Thanks <em>a lot</em></p>\n",
        likes_count: 4,
        revisions_count: 0,
        is_resolution: true,
        created_at: Time.current.iso8601,
        edited_at: nil,
        is_deleted: false,
        is_being_checked: false,
        moderation: nil
      }

      assert_equal expected, Forum::SerializePost.(post.reload, nil)
    end
  end

  test "a deleted opening post is a placeholder for everyone, moderators included" do
    thread = create :forum_thread
    deleted = create :forum_post, thread:, number: 1, deleted_at: Time.current

    [nil, deleted.user, create(:user), create(:user, roles: [:moderator])].each do |viewer|
      data = Forum::SerializePost.(deleted, viewer)

      assert data[:is_deleted]
      assert_equal 1, data[:number]
      assert_nil data[:author]
      assert_nil data[:moderation]
      assert_equal "", data[:content_markdown]
    end
  end

  test "a flagged post is pending moderation for others, and shown to its author and moderators" do
    create :user, :system
    thread = create :forum_thread
    create(:forum_post, thread:)
    flagged = create :forum_post, thread:, user: maturing_user, content_markdown: "Buy my course"
    Moderation::ReportContent.(flagged, create(:user, roles: [:staff]), "Spam")
    item = flagged.reload.moderation_items.sole

    [nil, create(:user)].each do |viewer|
      data = Forum::SerializePost.(flagged, viewer)

      assert data[:is_being_checked]
      refute data[:is_deleted]
      assert_nil data[:author]
      assert_equal "", data[:content_markdown]
      assert_nil data[:moderation]
    end

    author_view = Forum::SerializePost.(flagged, flagged.user)
    assert_equal "Buy my course", author_view[:content_markdown]
    assert_equal({ state: "flagged", review_item_id: nil }, author_view[:moderation])

    moderator_view = Forum::SerializePost.(flagged, create(:user, roles: [:moderator]))
    assert_equal "Buy my course", moderator_view[:content_markdown]
    assert_equal({ state: "flagged", review_item_id: item.id }, moderator_view[:moderation])
  end

  test "a reported post by a trusted author is normal for others, and reported to moderators" do
    create :user, :system
    post = create :forum_post, user: create(:user, roles: [:staff]), content_markdown: "Hello"
    Moderation::ReportContent.(post, create(:user, roles: [:staff]), "Rude")
    item = post.reload.moderation_items.sole

    [nil, create(:user), post.user].each do |viewer|
      data = Forum::SerializePost.(post, viewer)

      refute data[:is_being_checked]
      assert_equal "Hello", data[:content_markdown]
      assert_nil data[:moderation]
    end

    moderator = create(:user, roles: [:moderator])
    assert_equal({ state: "reported", review_item_id: item.id }, Forum::SerializePost.(post, moderator)[:moderation])
    assert_equal({ state: "reported", review_item_id: item.id },
      Forum::SerializePost.(post, moderator, review_item_ids: { post.id => item.id })[:moderation])
    assert_nil Forum::SerializePost.(post, moderator, review_item_ids: {})[:moderation]

    Moderation::ApprovePost.(post, moderator)

    assert_nil Forum::SerializePost.(post.reload, moderator)[:moderation]
  end

  test "a post waiting for Jev is shown to its author and moderators with its state" do
    post = create :forum_post, moderation_status: :unchecked_presume_unsafe

    assert_equal "awaiting_check", Forum::SerializePost.(post, post.user)[:moderation][:state]
    assert_equal "awaiting_check", Forum::SerializePost.(post, create(:user, roles: [:moderator]))[:moderation][:state]
    assert Forum::SerializePost.(post, create(:user))[:is_being_checked]
  end

  test "a maturing author's post waiting for Jev is shown as normal" do
    post = create :forum_post, moderation_status: :unchecked_presume_safe

    data = Forum::SerializePost.(post, create(:user))
    assert_equal post.content_markdown, data[:content_markdown]
    assert_nil data[:moderation]
  end

  test "a post by an author in purgatory is being checked for others" do
    author = create :user, moderation_status: :purgatory
    post = create :forum_post, user: author

    data = Forum::SerializePost.(post, create(:user))
    assert data[:is_being_checked]
    assert_nil data[:author]
    assert_equal({ state: "author_in_purgatory", review_item_id: nil }, Forum::SerializePost.(post, author)[:moderation])
    assert_equal({ state: "author_in_purgatory", review_item_id: nil },
      Forum::SerializePost.(post, create(:user, roles: [:moderator]))[:moderation])
  end

  test "a moderator gets the open review item of a post by an author in purgatory" do
    create :user, :system
    post = create :forum_post, user: create(:user, roles: [:staff])
    Moderation::ReportContent.(post, create(:user, roles: [:staff]), "Rude")
    item = post.reload.moderation_items.sole
    post.user.update_column(:moderation_status, :purgatory)

    moderator = create(:user, roles: [:moderator])
    assert_equal({ state: "author_in_purgatory", review_item_id: item.id }, Forum::SerializePost.(post, moderator)[:moderation])
    assert_equal({ state: "author_in_purgatory", review_item_id: nil }, Forum::SerializePost.(post, post.user)[:moderation])
  end

  test "a post by a disabled author shows as deleted to everyone but moderators" do
    post = create :forum_post, user: create(:user, moderation_status: :disabled)

    data = Forum::SerializePost.(post, create(:user))
    assert data[:is_deleted]
    refute data[:is_being_checked]
    assert_nil data[:author]
    assert_equal "author_disabled", Forum::SerializePost.(post, create(:user, roles: [:moderator]))[:moderation][:state]
  end

  test "a flagged post by a disabled author no longer needs checking" do
    create :user, :system
    post = create :forum_post, user: maturing_user, content_markdown: "Buy my course"
    Moderation::ReportContent.(post, create(:user, roles: [:staff]), "Spam")
    assert post.reload.moderation_flagged?
    Moderation::UpdateUserStatus.(post.user, :disabled, create(:user, roles: [:moderator]))

    data = Forum::SerializePost.(post.reload, create(:user, roles: [:moderator]))
    assert_equal({ state: "author_disabled", review_item_id: nil }, data[:moderation])
  end

  test "a reply to a disabled author's reply links to it for moderators only, as it isn't on the page for others" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    hidden = create :forum_post, thread:, user: create(:user, moderation_status: :disabled)
    reply = create :forum_post, thread:, reply_to_post: hidden

    assert_nil Forum::SerializePost.(reply.reload, nil)[:reply_to_post_number]
    assert_equal 2, Forum::SerializePost.(reply, create(:user, roles: [:moderator]))[:reply_to_post_number]
  end

  test "a reply to a reply waiting for Jev links to it only for those who see it" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    waiting = create :forum_post, thread:, moderation_status: :unchecked_presume_unsafe
    reply = create :forum_post, thread:, reply_to_post: waiting

    assert_nil Forum::SerializePost.(reply.reload, create(:user))[:reply_to_post_number]
    assert_equal 2, Forum::SerializePost.(reply, waiting.user)[:reply_to_post_number]
  end

  test "a reply to a deleted opening post still links to it" do
    thread = create :forum_thread
    deleted = create :forum_post, thread:, number: 1, deleted_at: Time.current
    reply = create :forum_post, thread:, reply_to_post: deleted

    assert_equal 1, Forum::SerializePost.(reply.reload, nil)[:reply_to_post_number]
  end
end
