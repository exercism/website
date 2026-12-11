require "test_helper"

# These tests run the real moderation commands from end to end.
# Only the call to Jev is stubbed.
class ModerationPipelinesTest < ActionDispatch::IntegrationTest
  setup { @system_user = create :user, :system }

  def untrusted_user = create(:user, roles: [])

  def trusted_user = create(:user, roles: [:staff])

  def jev_says(result) = Moderation::CheckWithJev.stubs(:call).returns(result)

  def jev_is_down = Moderation::CheckWithJev.stubs(:call).raises(Moderation::CheckWithJev::Unavailable)

  def jev_is_not_asked = Moderation::CheckWithJev.expects(:call).never

  def new_comment(author) = Solution::Comment::Create.(author, create(:practice_solution), "Check out my site")

  def setup_request
    request = create :mentor_request
    iteration = create :iteration, submission: create(:submission, solution: request.solution)
    [request, iteration]
  end

  def first_post(mentor, request, iteration, content = "Buy my course")
    Mentor::Discussion::Create.(mentor, request, iteration.idx, content)
  end

  def deferred_checks = enqueued_jobs.select { |job| job["arguments"].first == Moderation::CheckContent.name }

  def make_flagged_comment_with_reports(author)
    comment = create :solution_comment, author:, moderation_status: :checked
    reporters = Array.new(2) { create :user, roles: [:staff] }
    reporters.each { |reporter| Moderation::ReportContent.(comment, reporter, "Rude") }
    [comment, reporters]
  end

  # Comments by students

  test "an untrusted student's comment is hidden until Jev passes it, then it is visible" do
    jev_says jev_passed
    comment = new_comment(untrusted_user)
    assert comment.moderation_unchecked_presume_unsafe?
    refute comment.visible_to?(create(:user))

    perform_enqueued_jobs

    assert comment.reload.moderation_checked?
    assert comment.visible_to?(create(:user))
    assert_equal [comment], ModerationCheck.all.map(&:record)
  end

  test "an untrusted student's comment that Jev flags is flagged and the student goes into purgatory" do
    author = untrusted_user
    jev_says jev_flagged
    comment = new_comment(author)

    perform_enqueued_jobs

    assert comment.reload.moderation_flagged?
    assert author.reload.in_purgatory?
    item = ModerationItem.find_by!(subject: comment)
    assert_equal ["jev", "spam", "Check out my site", "open"], [item.source, item.flagged_question, item.content_snapshot, item.state]
    check = ModerationCheck.find_by!(record: comment)
    assert_equal ["flagged", "spam", author], [check.result_status, check.flagged_question, check.user]
  end

  test "a maturing student's comment is visible while it waits, and only that comment is flagged if Jev flags it" do
    author = maturing_user
    jev_says jev_flagged
    comment = new_comment(author)
    other_comment = create :solution_comment, author:, moderation_status: :approved
    assert comment.moderation_unchecked_presume_safe?
    assert comment.visible_to?(create(:user))

    perform_enqueued_jobs

    assert comment.reload.moderation_flagged?
    assert other_comment.reload.moderation_approved?
    assert author.reload.moderation_none?
  end

  test "a trusted student's comment is skipped without asking Jev" do
    jev_is_not_asked

    comment = new_comment(trusted_user)
    perform_enqueued_jobs

    assert comment.reload.moderation_skipped?
    assert_equal 0, ModerationCheck.count
  end

  test "if Jev is unavailable, the comment stays unchecked, the check fails for Sidekiq to retry, and the next run completes it" do
    jev_is_down
    comment = new_comment(untrusted_user)

    assert_raises(Moderation::CheckWithJev::Unavailable) { Moderation::CheckContent.(record: comment) }

    assert comment.reload.moderation_unchecked_presume_unsafe?
    assert_equal ["unavailable"], ModerationCheck.where(record: comment).pluck(:result_status)

    jev_says jev_passed
    Moderation::CheckContent.(record: comment)

    assert comment.reload.moderation_checked?
  end

  test "notifications about an untrusted mentor's reply are held until Jev passes the reply" do
    mentor = untrusted_user
    discussion = create(:mentor_discussion, mentor:)
    iteration = create :iteration, submission: create(:submission, solution: discussion.solution)
    jev_says jev_passed
    post = Mentor::Discussion::ReplyByMentor.(discussion, iteration, "Nice work")
    notification = User::Notification.find_by!(user: discussion.student)
    User::Notification::Activate.(notification)
    assert notification.reload.pending?

    perform_enqueued_jobs

    assert post.reload.moderation_checked?
    assert notification.reload.unread?
  end

  # A mentor's first post

  test "a first post that Jev passes creates the discussion with a checked post and no later check" do
    mentor = untrusted_user
    request, iteration = setup_request
    jev_says jev_passed

    discussion = first_post(mentor, request, iteration, "Hello")

    assert_equal "checked", discussion.posts.first.moderation_status
    assert_empty deferred_checks
    check = ModerationCheck.last
    assert_equal [mentor, nil, "passed"], [check.user, check.record, check.result_status]
  end

  test "a first post that Jev flags from an untrusted mentor creates no discussion and puts the mentor in purgatory" do
    mentor = untrusted_user
    request, iteration = setup_request
    create :mentor_request_lock, request:, locked_by: mentor
    jev_says jev_flagged

    assert_raises(MentorFirstPostFlaggedError) { first_post(mentor, request, iteration) }

    assert_equal 0, Mentor::Discussion.count
    refute request.reload.locked?
    assert request.pending?
    assert mentor.reload.in_purgatory?
    item = ModerationItem.last
    assert_equal [mentor, "Buy my course"], [item.subject, item.content_snapshot]
    check = ModerationCheck.last
    assert_equal ["flagged", nil], [check.result_status, check.record]
  end

  test "a first post that Jev flags from a maturing mentor makes an item about the mentor and leaves them as they are" do
    mentor = maturing_user
    request, iteration = setup_request
    jev_says jev_flagged

    assert_raises(MentorFirstPostFlaggedError) { first_post(mentor, request, iteration) }

    assert_equal 0, Mentor::Discussion.count
    assert mentor.reload.moderation_none?
    assert_equal [mentor, "Buy my course"], [ModerationItem.last.subject, ModerationItem.last.content_snapshot]
  end

  test "if Jev is unavailable for a first post, the discussion is created, the post is unchecked and a check is scheduled" do
    request, iteration = setup_request
    jev_is_down

    discussion = first_post(untrusted_user, request, iteration, "Hello")

    assert_equal "unchecked_presume_unsafe", discussion.posts.first.moderation_status
    assert_equal 1, deferred_checks.size
  end

  # Reports

  test "a report on a trusted author's post makes an item and leaves the post visible" do
    comment = create :solution_comment, author: trusted_user
    reporter = create :user, roles: [:staff]

    Moderation::ReportContent.(comment, reporter, "Rude")

    assert comment.reload.moderation_skipped?
    assert_equal [comment, reporter], [ModerationItem.last.subject, ModerationItem.last.reporter]
  end

  test "a report on a maturing author's post flags the post" do
    author = maturing_user
    comment = create(:solution_comment, author:)

    Moderation::ReportContent.(comment, create(:user, roles: [:staff]), "Rude")

    assert comment.reload.moderation_flagged?
    assert author.reload.moderation_none?
  end

  test "a report on an untrusted author's post puts the author in purgatory and leaves the post" do
    author = untrusted_user
    comment = create :solution_comment, author:, content_markdown: "Spammy"

    Moderation::ReportContent.(comment, create(:user, roles: [:staff]), "Spam")

    assert author.reload.in_purgatory?
    assert comment.reload.moderation_skipped?
    assert_equal [author, "Spammy"], [ModerationItem.last.subject, ModerationItem.last.content_snapshot]
  end

  test "a reporter can make ten reports a day" do
    reporter = create :user, roles: [:staff]
    author = trusted_user
    Moderation::ReportContent::DAILY_LIMIT.times { Moderation::ReportContent.(create(:solution_comment, author:), reporter, "Rude") }

    assert_raises(Moderation::ReportContent::DailyLimitReached) do
      Moderation::ReportContent.(create(:solution_comment, author:), reporter, "Rude")
    end
  end

  test "a user cannot report their own post" do
    comment = create :solution_comment, author: trusted_user

    assert_raises(Moderation::ReportContent::NotAllowed) { Moderation::ReportContent.(comment, comment.author, "Rude") }
    assert_equal 0, ModerationItem.count
  end

  # Edits

  test "editing a checked or approved post by an untrusted author sends it back through the check" do
    author = untrusted_user

    %i[checked approved].each do |status|
      comment = create :solution_comment, author:, moderation_status: status
      jev_says jev_passed

      Solution::Comment::Update.(comment, "Edited text")
      assert comment.reload.moderation_unchecked_presume_unsafe?

      perform_enqueued_jobs
      assert comment.reload.moderation_checked?
    end
  end

  test "an untrusted author's edit takes back the unread notification about the post until Jev passes it" do
    post = create :mentor_discussion_post, author: untrusted_user, moderation_status: :checked
    notification = create :mentor_replied_to_discussion_notification, params: { discussion_post: post }
    User::Notification::Activate.(notification)
    assert notification.reload.unread?

    Mentor::DiscussionPost::Update.(post, "Edited text")

    assert post.reload.moderation_unchecked_presume_unsafe?
    assert notification.reload.pending?

    jev_says jev_passed
    perform_enqueued_jobs(only: ->(job) { job[:args].first == Moderation::CheckContent.name })
    perform_notification_activations

    assert post.reload.moderation_checked?
    assert notification.reload.unread?
  end

  # Moderator decisions

  test "approving a flagged post dismisses all its reports and counts them as dismissed for each reporter" do
    comment, reporters = make_flagged_comment_with_reports(maturing_user)
    assert comment.reload.moderation_flagged?

    Moderation::UpdateContentStatus.(comment, :approved, actor: create(:user, roles: [:moderator]))

    assert comment.reload.moderation_approved?
    assert_equal %w[dismissed dismissed], comment.moderation_items.map(&:state)
    reporters.each { |reporter| assert_equal ["dismissed"], ModerationItem.where(reporter:).map(&:state) }
  end

  test "rejecting a flagged post hides it from other people" do
    comment, = make_flagged_comment_with_reports(maturing_user)

    Moderation::UpdateContentStatus.(comment, :rejected, actor: create(:user, roles: [:moderator]))

    assert comment.reload.moderation_rejected?
    refute comment.visible_to?(create(:user))
    assert_equal %w[resolved resolved], comment.moderation_items.map(&:state)
  end

  test "approving a flagged post releases the notifications held for it" do
    mentor = maturing_user
    discussion = create(:mentor_discussion, mentor:)
    iteration = create :iteration, submission: create(:submission, solution: discussion.solution)
    jev_says jev_flagged
    post = Mentor::Discussion::ReplyByMentor.(discussion, iteration, "Visit my site")
    perform_enqueued_jobs
    notification = User::Notification.find_by!(user: discussion.student)
    assert post.reload.moderation_flagged?
    assert notification.reload.pending?

    Moderation::UpdateContentStatus.(post, :approved, actor: create(:user, roles: [:moderator]))
    perform_notification_activations

    assert notification.reload.unread?
  end

  test "approving a user in purgatory releases the notifications held for their content" do
    mentor = untrusted_user
    discussion = create(:mentor_discussion, mentor:)
    iteration = create :iteration, submission: create(:submission, solution: discussion.solution)
    jev_says jev_flagged
    Mentor::Discussion::ReplyByMentor.(discussion, iteration, "Buy my course")
    perform_enqueued_jobs
    notification = User::Notification.find_by!(user: discussion.student)
    assert mentor.reload.in_purgatory?
    assert notification.reload.pending?

    Moderation::ApproveUser.(mentor, create(:user, roles: [:moderator]))
    perform_notification_activations

    assert mentor.reload.moderation_approved?
    assert notification.reload.unread?
  end

  test "disabling a user hides all their content" do
    author = untrusted_user
    comments = create_list :solution_comment, 2, author:, moderation_status: :checked
    viewer = create :user

    Moderation::UpdateUserStatus.(author, :disabled, create(:user, roles: [:moderator]))

    comments.each { |comment| refute comment.reload.visible_to?(viewer) }
  end
end
