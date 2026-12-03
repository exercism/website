require "test_helper"

class Mentor::Discussion::CreateTest < ActiveSupport::TestCase
  test "creates discussion" do
    freeze_time do
      mentor = create :user
      solution = create :practice_solution
      request = create(:mentor_request, solution:)
      submission = create(:submission, solution:)
      iteration = create(:iteration, submission:)
      content_markdown = "Some interesting info"

      Mentor::Discussion::Create.(mentor, request, iteration.idx, content_markdown)

      assert_equal 1, Mentor::Discussion.count

      discussion = Mentor::Discussion.last
      assert_equal mentor, discussion.mentor
      assert_equal request, discussion.request
      assert_equal request.solution, discussion.solution
      assert_equal Time.current, discussion.awaiting_student_since
      assert_nil discussion.awaiting_mentor_since

      assert_equal 1, discussion.posts.count
      assert_equal content_markdown, discussion.posts.first.content_markdown
      assert_equal mentor, discussion.posts.first.author
    end
  end

  test "creates notification" do
    request = create :mentor_request
    submission = create :submission, solution: request.solution
    iteration = create(:iteration, submission:)
    user = request.solution.user
    Mentor::Discussion::Create.(create(:user), request, iteration.idx, "foobar")

    assert_equal 1, user.notifications.size
    assert_instance_of User::Notifications::MentorStartedDiscussionNotification, User::Notification.where(user:).first
  end

  test "updates num_discussions on relationship record" do
    request = create :mentor_request
    submission = create :submission, solution: request.solution
    iteration = create(:iteration, submission:)
    student = request.solution.user
    mentor = create :user
    Mentor::Discussion::Create.(mentor, request, iteration.idx, "foobar")

    rel = Mentor::StudentRelationship.find_by!(mentor:, student:)
    assert_equal 1, rel.num_discussions
    refute rel.favorited?
  end

  test "fulfils request" do
    solution = create :practice_solution
    request = create(:mentor_request, solution:)
    submission = create(:submission, solution:)
    iteration = create(:iteration, submission:)

    assert_equal :pending, request.status
    Mentor::Discussion::Create.(create(:user), request, iteration.idx, "foo")
    assert_equal :fulfilled, request.reload.status
  end

  test "discussion not created if request fails" do
    solution = create :practice_solution
    request = create(:mentor_request, solution:)
    submission = create(:submission, solution:)
    iteration = create(:iteration, submission:)

    request.expects(:fulfilled!).raises(RuntimeError)

    begin
      Mentor::Discussion::Create.(create(:user), request, iteration.idx, "foo")
    rescue RuntimeError
    end

    assert_equal :pending, request.reload.status
    refute Mentor::Discussion.exists?
  end

  test "request not fullfiled if discussion fails" do
    solution = create :practice_solution
    request = create(:mentor_request, solution:)
    submission = create(:submission, solution:)
    iteration = create(:iteration, submission:)

    Mentor::Discussion.expects(:create!).raises(RuntimeError)

    begin
      Mentor::Discussion::Create.(create(:user), request, iteration.idx, "foo")
    rescue RuntimeError
    end

    assert_equal :pending, request.reload.status
    refute Mentor::Discussion.exists?
  end

  test "request not fullfiled if content is blank" do
    solution = create :practice_solution
    request = create(:mentor_request, solution:)
    submission = create(:submission, solution:)
    iteration = create(:iteration, submission:)

    begin
      Mentor::Discussion::Create.(create(:user), request, iteration.idx, " \n ")
    rescue ActiveRecord::RecordInvalid
    end

    assert_equal :pending, request.reload.status
    refute Mentor::Discussion.exists?
  end

  test "request not fullfiled if locked" do
    mentor = create :user
    solution = create :practice_solution
    request = create(:mentor_request, solution:)
    request.expects(:lockable_by?).with(mentor).returns(false)
    submission = create(:submission, solution:)
    iteration = create(:iteration, submission:)

    assert_raises SolutionLockedByAnotherMentorError do
      Mentor::Discussion::Create.(mentor, request, iteration.idx, "foobar")
    end

    assert_equal :pending, request.reload.status
    refute Mentor::Discussion.exists?
  end

  test "request not fullfiled if mentoring own solution" do
    user = create :user
    solution = create(:practice_solution, user:)
    request = create(:mentor_request, solution:)
    submission = create(:submission, solution:)
    iteration = create(:iteration, submission:)

    assert_raises StudentCannotMentorThemselvesError do
      Mentor::Discussion::Create.(user, request, iteration.idx, "foobar")
    end

    assert_equal :pending, request.reload.status
    refute Mentor::Discussion.exists?
  end

  test "removes locks" do
    mentor = create :user
    solution = create :practice_solution
    request = create(:mentor_request, solution:)
    submission = create(:submission, solution:)
    iteration = create(:iteration, submission:)
    content_markdown = "Some interesting info"
    create :mentor_request_lock, request:, locked_by: mentor

    Mentor::Discussion::Create.(mentor, request, iteration.idx, content_markdown)

    assert_empty Mentor::RequestLock.where(request:)
  end

  def flagged_result = Moderation::Result.flagged(question: :spam, scores: { spam: 0.9, abuse: 0.0, inappropriate: 0.0 })

  def setup_request
    request = create :mentor_request
    iteration = create :iteration, submission: create(:submission, solution: request.solution)
    [request, iteration]
  end

  test "a flagged first post from an untrusted mentor creates no discussion, frees the request and sends the mentor to purgatory" do
    create :user, :system
    mentor = create :user, roles: []
    request, iteration = setup_request
    create :mentor_request_lock, request:, locked_by: mentor
    Moderation::CheckWithJev.expects(:call).with("Buy my course").returns(flagged_result)

    assert_raises(MentorFirstPostFlaggedError) { Mentor::Discussion::Create.(mentor, request, iteration.idx, "Buy my course") }

    assert_equal 0, Mentor::Discussion.count
    assert request.reload.pending?
    refute request.locked?
    assert mentor.reload.in_purgatory?
    item = ModerationItem.last
    assert_equal [mentor, "jev", "spam", "Buy my course"], [item.subject, item.source, item.flagged_question, item.content_snapshot]
  end

  test "a flagged first post from a maturing mentor makes an item and leaves the mentor as they are" do
    create :user, :system
    mentor = create :user, roles: []
    mentor.data.update!(insiders_status: :active)
    request, iteration = setup_request
    Moderation::CheckWithJev.expects(:call).returns(flagged_result)

    assert_raises(MentorFirstPostFlaggedError) { Mentor::Discussion::Create.(mentor.reload, request, iteration.idx, "Buy my course") }

    assert mentor.reload.moderation_none?
    assert_equal [mentor, "Buy my course"], [ModerationItem.last.subject, ModerationItem.last.content_snapshot]
  end

  test "a first post that passes is saved as checked and not checked again" do
    mentor = create :user, roles: []
    request, iteration = setup_request
    Moderation::CheckWithJev.expects(:call).once.returns(Moderation::Result.passed(scores: {}))

    Mentor::Discussion::Create.(mentor, request, iteration.idx, "Hello")

    refute(enqueued_jobs.any? { |job| job["arguments"].first == Moderation::CheckContent.name })

    assert Mentor::DiscussionPost.last.moderation_checked?
    assert_equal ["passed"], ModerationCheck.pluck(:result_status)
  end

  test "carries on and queues the normal check when Jev is down" do
    mentor = create :user, roles: []
    request, iteration = setup_request
    Moderation::CheckWithJev.expects(:call).raises(Moderation::CheckWithJev::Unavailable)

    assert_enqueued_with(job: MandateJob, args: ->(args) { args[0] == Moderation::CheckContent.name }) { Mentor::Discussion::Create.(mentor, request, iteration.idx, "Hello") }

    assert_equal 1, Mentor::Discussion.count
    assert Mentor::DiscussionPost.last.moderation_unchecked_presume_unsafe?
    assert_equal ["unavailable"], ModerationCheck.pluck(:result_status)
  end

  test "does not ask Jev about a trusted mentor" do
    request, iteration = setup_request
    Moderation::CheckWithJev.expects(:call).never

    Mentor::Discussion::Create.(create(:user, roles: [:staff]), request, iteration.idx, "Hello")

    assert_equal 1, Mentor::Discussion.count
    assert Mentor::DiscussionPost.last.moderation_skipped?
    assert_equal 0, ModerationCheck.count
  end
end
