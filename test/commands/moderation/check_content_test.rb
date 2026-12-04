require "test_helper"

class Moderation::CheckContentTest < ActiveSupport::TestCase
  setup { create :user, :system }

  test "an untrusted author's unchecked record becomes checked when Jev passes it" do
    comment = create :solution_comment, author: create(:user, roles: []), moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).with(comment.content_markdown, has_key(:type)).returns(jev_passed)

    assert_equal :checked, Moderation::CheckContent.(record: comment)

    assert comment.reload.moderation_checked?
    check = ModerationCheck.find_by(record: comment)
    assert_equal ["passed", nil], [check.result_status, check.flagged_question]
  end

  test "flags the record and puts an untrusted author in purgatory when Jev flags it" do
    author = create :user, roles: []
    comment = create :solution_comment, author:, moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).returns(jev_flagged)

    assert_equal :flagged, Moderation::CheckContent.(record: comment)

    assert comment.reload.moderation_flagged?
    assert author.reload.in_purgatory?
    item = ModerationItem.find_by(subject: comment)
    assert_equal ["jev", "spam", comment.content_markdown], [item.source, item.flagged_question, item.content_snapshot]
    check = ModerationCheck.find_by(record: comment)
    assert_equal %w[flagged spam], [check.result_status, check.flagged_question]
  end

  test "flags only the record when Jev flags a maturing author" do
    author = maturing_user
    comment = create :solution_comment, author:, moderation_status: :unchecked_presume_safe
    Moderation::CheckWithJev.expects(:call).returns(jev_flagged)

    assert_equal :flagged, Moderation::CheckContent.(record: comment)

    assert comment.reload.moderation_flagged?
    assert author.reload.moderation_none?
  end

  test "a trusted author's record is not checked with Jev" do
    comment = create :solution_comment, author: create(:user, roles: [:staff]), moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).never

    assert_equal :skipped, Moderation::CheckContent.(record: comment)

    assert comment.reload.moderation_skipped?
    assert_equal 0, ModerationCheck.count
  end

  test "a record whose author is approved while it waits becomes visible" do
    author = create :user, roles: []
    comment = create :solution_comment, author:, moderation_status: :unchecked_presume_unsafe
    Moderation::UpdateUserStatus.(author, :approved, create(:user, roles: [:moderator]))

    Moderation::CheckContent.(record: comment)

    assert comment.reload.visible_to?(create(:user))
  end

  test "a record that a moderator has already decided on is left alone" do
    Moderation::CheckWithJev.expects(:call).never

    %i[approved rejected flagged].each do |status|
      comment = create :solution_comment, author: create(:user, roles: []), moderation_status: status

      assert_equal status, Moderation::CheckContent.(record: comment)

      assert_equal status.to_s, comment.reload.moderation_status
    end
  end

  test "a disabled author's record stays unchecked" do
    author = create :user, moderation_status: :disabled
    comment = create :solution_comment, author:, moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).never

    assert_equal :unchecked_presume_unsafe, Moderation::CheckContent.(record: comment)

    assert comment.reload.moderation_unchecked_presume_unsafe?
  end

  test "sends the notifications held back while the record was unchecked" do
    post = create :mentor_discussion_post, author: create(:user, roles: []), moderation_status: :unchecked_presume_unsafe
    notification = create(:mentor_replied_to_discussion_notification, user: post.discussion.student, params: { discussion_post: post })
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    Moderation::CheckWithJev.expects(:call).returns(jev_passed)
    Moderation::CheckContent.(record: post)

    assert notification.reload.unread?
  end

  test "keeps the record unchecked and checks again in a minute when Jev is unavailable" do
    comment = create :solution_comment, author: create(:user, roles: []), moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).raises(Moderation::CheckWithJev::Unavailable)

    assert_enqueued_with(job: MandateJob, args: [Moderation::CheckContent.name, { record: comment }], at: 1.minute.from_now) do
      assert_equal :unchecked_presume_unsafe, Moderation::CheckContent.(record: comment)
    end

    assert comment.reload.moderation_unchecked_presume_unsafe?
    assert_equal ["unavailable"], ModerationCheck.where(record: comment).pluck(:result_status)
  end

  test "returns checked for text that Jev passes, and records the check against the author" do
    author = create :user, roles: []
    Moderation::CheckWithJev.expects(:call).with("Hello", has_key(:type)).returns(jev_passed)

    assert_equal :checked, Moderation::CheckContent.(author:, content: "Hello", in_reply_to: create(:mentor_request))

    check = ModerationCheck.last
    assert_equal [author, nil, "passed"], [check.user, check.record, check.result_status]
  end

  test "returns flagged for text that Jev flags, and flags the author" do
    author = create :user, roles: []
    Moderation::CheckWithJev.expects(:call).returns(jev_flagged)

    assert_equal :flagged, Moderation::CheckContent.(author:, content: "Buy my course", in_reply_to: create(:mentor_request))

    assert author.reload.in_purgatory?
  end

  test "returns skipped for a trusted author's text without asking Jev" do
    Moderation::CheckWithJev.expects(:call).never

    assert_equal :skipped,
      Moderation::CheckContent.(author: create(:user, roles: [:staff]), content: "Hello", in_reply_to: create(:mentor_request))
  end

  test "returns the unchecked status for text when Jev is unavailable" do
    Moderation::CheckWithJev.expects(:call).raises(Moderation::CheckWithJev::Unavailable).twice

    assert_equal :unchecked_presume_unsafe,
      Moderation::CheckContent.(author: create(:user, roles: []), content: "Hello", in_reply_to: create(:mentor_request))
    assert_equal :unchecked_presume_safe,
      Moderation::CheckContent.(author: maturing_user, content: "Hello", in_reply_to: create(:mentor_request))
  end

  test "needs a record, or an author and content" do
    assert_raises(ArgumentError) { Moderation::CheckContent.() }
    assert_raises(ArgumentError) { Moderation::CheckContent.(content: "Hello") }
  end
end
