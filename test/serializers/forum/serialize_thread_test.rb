require "test_helper"

class Forum::SerializeThreadTest < ActiveSupport::TestCase
  test "counts the people watching, leaving out those who muted it" do
    thread = create :forum_thread
    2.times { create :forum_thread_watch, thread:, watching: true }
    create :forum_thread_watch, thread:, watching: false

    assert_equal 2, Forum::SerializeThread.(thread.reload)[:watchers_count]
  end

  test "summarises the answer, with who marked it" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    answer = create :forum_post, thread:, content_markdown: "Use a *mutex*."
    moderator = create :user, roles: [:moderator]
    Forum::Thread::MarkResolution.(thread, answer, moderator)

    summary = Forum::SerializeThread.(thread.reload)[:resolution_post]

    assert_equal [answer.id, 2, answer.user.handle, "Use a mutex.", moderator.handle],
      [summary[:id], summary[:number], summary.dig(:author, :handle), summary[:excerpt], summary.dig(:marked_by, :handle)]
  end

  test "leaves out the answer's author and text while it is being checked" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    answer = create(:forum_post, thread:)
    Forum::Thread::MarkResolution.(thread, answer, thread.user)
    answer.update_column(:moderation_status, :flagged)

    summary = Forum::SerializeThread.(thread.reload)[:resolution_post]

    assert_nil summary[:author]
    assert_equal "", summary[:excerpt]
  end

  test "leaves out the answer's author and text while it waits for Jev, or if its author is disabled" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user
    answer = create(:forum_post, thread:)
    Forum::Thread::MarkResolution.(thread, answer, thread.user)

    answer.update_column(:moderation_status, :unchecked_presume_unsafe)
    summary = Forum::SerializeThread.(thread.reload)[:resolution_post]
    assert_equal [nil, ""], [summary[:author], summary[:excerpt]]

    answer.update_column(:moderation_status, :skipped)
    answer.user.update_column(:moderation_status, User.moderation_statuses[:disabled])
    summary = Forum::SerializeThread.(thread.reload)[:resolution_post]
    assert_equal [nil, ""], [summary[:author], summary[:excerpt]]
  end
end
