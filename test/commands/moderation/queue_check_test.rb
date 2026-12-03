require "test_helper"

class Moderation::QueueCheckTest < ActiveJob::TestCase
  test "an untrusted author's content is saved as checking and checked in a job" do
    comment = create :solution_comment, author: create(:user, roles: [])

    assert_enqueued_with(job: MandateJob, args: [Moderation::CheckContent.name, comment]) { Moderation::QueueCheck.(comment) }

    assert comment.reload.moderation_checking?
  end

  test "a maturing author's content stays visible and is checked in a job" do
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)
    comment = create :solution_comment, author: author.reload

    assert_enqueued_with(job: MandateJob, args: [Moderation::CheckContent.name, comment]) { Moderation::QueueCheck.(comment) }

    assert comment.reload.moderation_none?
  end

  test "a trusted author's content is not checked" do
    comment = create :solution_comment, author: create(:user, roles: [:staff])

    assert_no_enqueued_jobs { Moderation::QueueCheck.(comment) }

    assert comment.reload.moderation_none?
  end

  test "editing approved content sets it back to none before it is checked again" do
    author = create :user, roles: []
    author.data.update!(insiders_status: :active)
    comment = create :solution_comment, author: author.reload, moderation_status: :approved

    assert_enqueued_jobs(1) { Moderation::QueueCheck.(comment, edited: true) }

    assert comment.reload.moderation_none?
  end

  test "editing approved content by a trusted author still sets it to none" do
    comment = create :solution_comment, author: create(:user, roles: [:staff]), moderation_status: :approved

    Moderation::QueueCheck.(comment, edited: true)

    assert comment.reload.moderation_none?
  end

  test "flagged and rejected content keeps its state" do
    author = create :user, roles: []

    %i[flagged rejected].each do |status|
      comment = create :solution_comment, author:, moderation_status: status

      assert_no_enqueued_jobs { Moderation::QueueCheck.(comment, edited: true) }

      assert_equal status.to_s, comment.reload.moderation_status
    end
  end

  test "the create command queues the check" do
    author = create :user, roles: []
    solution = create :practice_solution

    assert_enqueued_with(job: MandateJob, args: ->(args) { args[0] == Moderation::CheckContent.name }) do
      comment = Solution::Comment::Create.(author, solution, "Nice")
      assert comment.moderation_checking?
    end
  end
end
