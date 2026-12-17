require "test_helper"

class Moderation::CheckReplacementTest < ActiveSupport::TestCase
  setup do
    create :user, :system
    @author = create :user, roles: []
    @thread = create :forum_thread, user: @author, title: "A new title"
    @opening = create :forum_post, thread: @thread, user: @author, moderation_status: :checked
  end

  test "a flagged title gets a review item that keeps the old title, and nothing is hidden" do
    Moderation::CheckWithJev.expects(:call).with("A new title", type: :forum_thread_title).returns(jev_flagged)

    check!

    item = ModerationItem.sole
    assert_equal [@thread, @opening, @author, "A new title", "An old title"],
      [item.subject, item.record, item.user, item.content_snapshot, item.replaced_text]
    assert item.state_open?
    assert @opening.reload.moderation_checked?
    assert @thread.reload.visible?
    assert_equal 1, ModerationCheck.where(record: @opening).count
  end

  test "a title Jev passes gets no review item" do
    Moderation::CheckWithJev.expects(:call).returns(jev_passed)

    check!

    assert_empty ModerationItem.all
  end

  test "a trusted author's title isn't checked" do
    @author.update!(roles: [:staff])
    Moderation::CheckWithJev.expects(:call).never

    check!
  end

  test "a title that has changed again isn't checked" do
    @thread.update!(title: "A newer title")
    Moderation::CheckWithJev.expects(:call).never

    check!
  end

  test "retries when Jev is unavailable" do
    Moderation::CheckWithJev.expects(:call).raises(Moderation::CheckWithJev::Unavailable)

    assert_raises(Moderation::CheckWithJev::Unavailable) { check! }
    assert_empty ModerationItem.all
  end

  private
  def check!
    Moderation::CheckReplacement.(
      subject: @thread, author: @author, text: "A new title", replaced_text: "An old title", record: @opening
    )
  end
end
