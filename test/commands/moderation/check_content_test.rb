require "test_helper"

class Moderation::CheckContentTest < ActiveSupport::TestCase
  def flagged_result = Moderation::Result.flagged(question: :spam, scores: { spam: 0.9, abuse: 0.0, inappropriate: 0.0 })

  def passed_result = Moderation::Result.passed(scores: { spam: 0.0, abuse: 0.0, inappropriate: 0.0 })

  test "an untrusted author's unchecked content becomes checked when Jev passes it" do
    create :user, :system
    comment = create :solution_comment, author: create(:user, roles: []), moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).with(comment.content_markdown).returns(passed_result)

    Moderation::CheckContent.(comment)

    assert comment.reload.moderation_checked?
    check = ModerationCheck.find_by(content: comment)
    assert_equal ["passed", nil], [check.result_status, check.flagged_question]
  end

  test "flags the content and puts an untrusted author in purgatory when Jev flags it" do
    create :user, :system
    author = create :user, roles: []
    comment = create :solution_comment, author:, moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).returns(flagged_result)

    Moderation::CheckContent.(comment)

    assert comment.reload.moderation_flagged?
    assert author.reload.in_purgatory?
    item = ModerationItem.find_by(subject: comment)
    assert_equal ["jev", "spam", comment.content_markdown], [item.source, item.flagged_question, item.content_snapshot]
    check = ModerationCheck.find_by(content: comment)
    assert_equal %w[flagged spam], [check.result_status, check.flagged_question]
  end

  test "flags only the content when Jev flags a maturing author" do
    create :user, :system
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)
    comment = create :solution_comment, author: author.reload, moderation_status: :unchecked_presume_safe
    Moderation::CheckWithJev.expects(:call).returns(flagged_result)

    Moderation::CheckContent.(comment)

    assert comment.reload.moderation_flagged?
    assert author.reload.moderation_none?
  end

  test "a trusted author's content is not checked with Jev and is marked skipped" do
    comment = create :solution_comment, author: create(:user, roles: [:staff]), moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).never

    Moderation::CheckContent.(comment)

    assert comment.reload.moderation_skipped?
    assert_equal 0, ModerationCheck.count
  end

  test "content that a moderator has already decided is left alone" do
    Moderation::CheckWithJev.expects(:call).never

    %i[approved rejected flagged].each do |status|
      comment = create :solution_comment, author: create(:user, roles: []), moderation_status: status

      Moderation::CheckContent.(comment)

      assert_equal status.to_s, comment.reload.moderation_status
    end
  end

  test "sends the notifications held back while the content was unchecked" do
    create :user, :system
    post = create :mentor_discussion_post, author: create(:user, roles: []), moderation_status: :unchecked_presume_unsafe
    notification = create(:mentor_replied_to_discussion_notification, user: post.discussion.student, params: { discussion_post: post })
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    Moderation::CheckWithJev.expects(:call).returns(passed_result)
    Moderation::CheckContent.(post)

    assert notification.reload.unread?
  end

  test "returns checked for a string that Jev passes, and records the check against the author" do
    author = create :user, roles: []
    Moderation::CheckWithJev.expects(:call).with("Hello").returns(passed_result)

    assert_equal :checked, Moderation::CheckContent.("Hello", author:)

    check = ModerationCheck.last
    assert_equal [author, nil, "passed"], [check.user, check.content, check.result_status]
  end

  test "returns flagged for a string that Jev flags, and flags the author" do
    create :user, :system
    author = create :user, roles: []
    Moderation::CheckWithJev.expects(:call).returns(flagged_result)

    assert_equal :flagged, Moderation::CheckContent.("Buy my course", author:)

    assert author.reload.in_purgatory?
  end

  test "returns skipped for a trusted author's string without asking Jev" do
    Moderation::CheckWithJev.expects(:call).never

    assert_equal :skipped, Moderation::CheckContent.("Hello", author: create(:user, roles: [:staff]))
  end

  test "returns unclassified for a string when Jev is unavailable" do
    Moderation::CheckWithJev.expects(:call).raises(Moderation::CheckWithJev::Unavailable)

    assert_equal :unclassified, Moderation::CheckContent.("Hello", author: create(:user, roles: []))
  end

  test "lets Sidekiq retry a record when Jev is unavailable" do
    comment = create :solution_comment, author: create(:user, roles: []), moderation_status: :unchecked_presume_unsafe
    Moderation::CheckWithJev.expects(:call).raises(Moderation::CheckWithJev::Unavailable)

    assert_raises(Moderation::CheckWithJev::Unavailable) { Moderation::CheckContent.(comment) }
  end

  test "a string needs an author" do
    assert_raises(ArgumentError) { Moderation::CheckContent.("Hello") }
  end
end
