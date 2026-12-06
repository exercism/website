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

  test "keeps the record unchecked and checks again in a minute the first time Jev is unavailable" do
    comment = create :solution_comment, author: create(:user, roles: []), moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).raises(Moderation::CheckWithJev::Unavailable)

    assert_enqueued_with(job: MandateJob, args: [Moderation::CheckContent.name, { record: comment, attempt: 1 }],
      at: 1.minute.from_now) do
      assert_equal :unchecked_presume_unsafe, Moderation::CheckContent.(record: comment)
    end

    assert comment.reload.moderation_unchecked_presume_unsafe?
    assert_equal ["unavailable"], ModerationCheck.where(record: comment).pluck(:result_status)
  end

  test "waits twice as long after each failure, up to an hour" do
    comment = create :solution_comment, author: create(:user, roles: []), moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.stubs(:call).raises(Moderation::CheckWithJev::Unavailable)

    assert_enqueued_with(job: MandateJob, args: [Moderation::CheckContent.name, { record: comment, attempt: 4 }],
      at: 8.minutes.from_now) do
      Moderation::CheckContent.(record: comment, attempt: 3)
    end

    assert_enqueued_with(job: MandateJob, args: [Moderation::CheckContent.name, { record: comment, attempt: 11 }],
      at: 1.hour.from_now) do
      Moderation::CheckContent.(record: comment, attempt: 10)
    end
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

  test "tells Jev what a record is, its thread and the post it replies to" do
    discussion = create :mentor_discussion
    create :mentor_discussion_post, discussion:, author: discussion.mentor, content_markdown: "How about a hash?"
    reply = create :mentor_discussion_post, discussion:, author: create(:user, roles: []), content_markdown: "Thanks!",
      moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).with(
      "Thanks!",
      type: :mentoring_post,
      thread_title: "Mentoring on #{discussion.track_title}: #{discussion.exercise_title}",
      replying_to: "How about a hash?"
    ).returns(jev_passed)

    Moderation::CheckContent.(record: reply)
  end

  test "tells Jev that a mentor's first reply answers the student's request" do
    request = create :mentor_request, comment_markdown: "Why does this fail?"
    Moderation::CheckWithJev.expects(:call).with(
      "Try a loop",
      type: :mentoring_first_reply,
      thread_title: "Mentoring on #{request.track_title}: #{request.exercise_title}",
      replying_to: "Why does this fail?"
    ).returns(jev_passed)

    Moderation::CheckContent.(author: create(:user, roles: []), content: "Try a loop", in_reply_to: request)
  end
end
