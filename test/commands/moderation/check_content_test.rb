require "test_helper"

class Moderation::CheckContentTest < ActiveSupport::TestCase
  def flagged_result = Moderation::Result.flagged(question: :spam, scores: { spam: 0.9, abuse: 0.0, inappropriate: 0.0 })

  def passed_result = Moderation::Result.not_flagged(scores: { spam: 0.0, abuse: 0.0, inappropriate: 0.0 })

  test "an untrusted author's checking content becomes none when Jev passes it" do
    create :user, :system
    comment = create :solution_comment, author: create(:user, roles: []), moderation_status: :checking
    Moderation::CheckWithJev.expects(:call).with(comment.content_markdown).returns(passed_result)

    Moderation::CheckContent.(comment)

    assert comment.reload.moderation_none?
  end

  test "flags the content and puts an untrusted author in purgatory when Jev flags it" do
    create :user, :system
    author = create :user, roles: []
    comment = create :solution_comment, author:, moderation_status: :checking
    Moderation::CheckWithJev.expects(:call).returns(flagged_result)

    Moderation::CheckContent.(comment)

    assert comment.reload.moderation_flagged?
    assert author.reload.in_purgatory?
    item = ModerationItem.find_by(subject: comment)
    assert_equal ["jev", "spam", comment.content_markdown], [item.source, item.flagged_question, item.content_snapshot]
  end

  test "flags only the content when Jev flags a maturing author" do
    create :user, :system
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)
    comment = create :solution_comment, author: author.reload
    Moderation::CheckWithJev.expects(:call).returns(flagged_result)

    Moderation::CheckContent.(comment)

    assert comment.reload.moderation_flagged?
    assert author.reload.moderation_none?
  end

  test "a trusted author's content is not checked and is cleared" do
    comment = create :solution_comment, author: create(:user, roles: [:staff]), moderation_status: :checking
    Moderation::CheckWithJev.expects(:call).never

    Moderation::CheckContent.(comment)

    assert comment.reload.moderation_none?
  end

  test "content that a moderator has already decided is left alone" do
    Moderation::CheckWithJev.expects(:call).never

    %i[approved rejected flagged].each do |status|
      comment = create :solution_comment, author: create(:user, roles: []), moderation_status: status

      Moderation::CheckContent.(comment)

      assert_equal status.to_s, comment.reload.moderation_status
    end
  end

  test "sends the notifications held back while the content was checking" do
    create :user, :system
    post = create :mentor_discussion_post, author: create(:user, roles: []), moderation_status: :checking
    notification = create(:mentor_replied_to_discussion_notification, user: post.discussion.student, params: { discussion_post: post })
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    Moderation::CheckWithJev.expects(:call).returns(passed_result)
    Moderation::CheckContent.(post)

    assert notification.reload.unread?
  end
end
