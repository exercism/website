require "test_helper"

class Moderation::ModerateTest < ActiveJob::TestCase
  def maturing_author
    create(:user, roles: []).tap { |author| author.data.update!(insiders_status: :active) }.reload
  end

  test "an untrusted author's content is hidden and checked in a job" do
    comment = create :solution_comment, author: create(:user, roles: []), moderation_status: :unclassified

    assert_enqueued_with(job: MandateJob, args: [Moderation::CheckContent.name, { record: comment }]) { Moderation::Moderate.(comment) }

    assert comment.reload.moderation_unchecked_presume_unsafe?
  end

  test "a maturing author's content stays visible and is checked in a job" do
    comment = create :solution_comment, author: maturing_author, moderation_status: :unclassified

    assert_enqueued_with(job: MandateJob, args: [Moderation::CheckContent.name, { record: comment }]) { Moderation::Moderate.(comment) }

    assert comment.reload.moderation_unchecked_presume_safe?
  end

  test "a trusted author's content is skipped and not checked" do
    comment = create :solution_comment, author: create(:user, roles: [:staff]), moderation_status: :unclassified

    assert_no_enqueued_jobs { Moderation::Moderate.(comment) }

    assert comment.reload.moderation_skipped?
  end

  test "checked and skipped content is left alone unless it was edited" do
    author = create :user, roles: []

    %i[checked skipped].each do |status|
      comment = create :solution_comment, author:, moderation_status: status

      assert_no_enqueued_jobs { Moderation::Moderate.(comment) }

      assert_equal status.to_s, comment.reload.moderation_status
    end
  end

  test "editing approved or checked content by an untrusted author checks it again" do
    author = create :user, roles: []

    %i[approved checked].each do |status|
      comment = create :solution_comment, author:, moderation_status: status

      assert_enqueued_jobs(1) { Moderation::Moderate.(comment, edited: true) }

      assert comment.reload.moderation_unchecked_presume_unsafe?
    end
  end

  test "editing approved content by a maturing author checks it again and keeps it visible" do
    comment = create :solution_comment, author: maturing_author, moderation_status: :approved

    assert_enqueued_jobs(1) { Moderation::Moderate.(comment, edited: true) }

    assert comment.reload.moderation_unchecked_presume_safe?
  end

  test "editing approved content by a trusted author skips the check" do
    comment = create :solution_comment, author: create(:user, roles: [:staff]), moderation_status: :approved

    assert_no_enqueued_jobs { Moderation::Moderate.(comment, edited: true) }

    assert comment.reload.moderation_skipped?
  end

  test "flagged and rejected content keeps its state" do
    author = create :user, roles: []

    %i[flagged rejected].each do |status|
      comment = create :solution_comment, author:, moderation_status: status

      assert_no_enqueued_jobs { Moderation::Moderate.(comment, edited: true) }

      assert_equal status.to_s, comment.reload.moderation_status
    end
  end

  test "content saved as its author is disabled is hidden, and gets its provisional status back when they are enabled" do
    author = create :user, roles: []
    comment = create :solution_comment, author:, moderation_status: :unclassified
    author.update_column(:moderation_status, User.moderation_statuses[:disabled])

    assert_no_enqueued_jobs { Moderation::Moderate.(comment) }

    assert comment.reload.moderation_author_disabled?
    Moderation::RestoreContentByAuthor.(author)
    assert comment.reload.moderation_unchecked_presume_unsafe?
  end

  test "a disabled author's content is left alone when a moderator edits it" do
    comment = create :solution_comment, moderation_status: :author_disabled

    assert_no_enqueued_jobs { Moderation::Moderate.(comment, edited: true) }

    assert comment.reload.moderation_author_disabled?
  end

  test "the create command queues the check" do
    author = create :user, roles: []
    solution = create :practice_solution

    assert_enqueued_with(job: MandateJob, args: ->(args) { args[0] == Moderation::CheckContent.name }) do
      comment = Solution::Comment::Create.(author, solution, "Nice")
      assert comment.moderation_unchecked_presume_unsafe?
    end
  end
end
