require "test_helper"

class DeleteExpiredForumAnonymousViewsJobTest < ActiveJob::TestCase
  test "deletes the views from over a day ago" do
    thread = create :forum_thread
    old = Forum::ThreadAnonymousView.create!(thread:, visitor_hash: "a" * 64, created_at: 25.hours.ago)
    recent = Forum::ThreadAnonymousView.create!(thread:, visitor_hash: "b" * 64, created_at: 23.hours.ago)

    DeleteExpiredForumAnonymousViewsJob.perform_now

    refute Forum::ThreadAnonymousView.exists?(old.id)
    assert Forum::ThreadAnonymousView.exists?(recent.id)
  end

  test "a visitor counts again once their view has expired" do
    thread = create :forum_thread
    Forum::Thread::RecordAnonymousView.(thread, "1.2.3.4")
    Forum::Thread::RecordAnonymousView.(thread, "1.2.3.4")
    assert_equal 1, thread.reload.views_count

    travel 25.hours do
      DeleteExpiredForumAnonymousViewsJob.perform_now
      Forum::Thread::RecordAnonymousView.(thread, "1.2.3.4")
    end

    assert_equal 2, thread.reload.views_count
  end
end
