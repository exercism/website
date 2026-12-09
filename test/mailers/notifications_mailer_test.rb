require "test_helper"

class NotificationsMailerTest < ActionMailer::TestCase
  test "mentor_started_discussion" do
    student = create :user, handle: "handle-6b48cf20"
    mentor = create :user, handle: "handle-84a8e4a1"
    solution = create :practice_solution, user: student
    exercise = solution.exercise
    discussion = create :mentor_discussion, mentor:, solution:, uuid: "d699426e31ca4ceaa953a9d3007526b0"
    notification = create :mentor_started_discussion_notification,
      status: :unread, user: student, params: { discussion: }

    email = NotificationsMailer.with(notification:).mentor_started_discussion
    subject = "#{mentor.handle} has started mentoring you on #{exercise.track.title}/#{exercise.title}"
    assert_email(email, student.email, subject, "mentor_started_discussion")
  end

  test "mentor_replied_to_discussion" do
    student = create :user, handle: "handle-6b48cf20"
    mentor = create :user, handle: "handle-84a8e4a1"
    solution = create :practice_solution, user: student
    exercise = solution.exercise
    discussion = create :mentor_discussion, mentor:, solution:, uuid: "d699426e31ca4ceaa953a9d3007526b0"
    discussion_post = create(:mentor_discussion_post, author: mentor, discussion:)
    notification = create :mentor_replied_to_discussion_notification,
      status: :unread, user: student, params: { discussion_post: }

    email = NotificationsMailer.with(notification:).mentor_replied_to_discussion
    subject = "#{mentor.handle} has commented in your discussion on #{exercise.track.title}/#{exercise.title}"
    assert_email(email, student.email, subject, "mentor_replied_to_discussion")
  end

  test "mentor_finished_discussion" do
    student = create :user, handle: "handle-6b48cf20"
    mentor = create :user, handle: "handle-84a8e4a1"
    solution = create :practice_solution, user: student
    exercise = solution.exercise
    discussion = create :mentor_discussion, mentor:, solution:, uuid: "d699426e31ca4ceaa953a9d3007526b0"
    notification = create :mentor_finished_discussion_notification,
      status: :unread, user: student, params: { discussion: }

    email = NotificationsMailer.with(notification:).mentor_finished_discussion
    subject = "[Mentoring] #{mentor.handle} has ended your discussion on #{exercise.track.title}/#{exercise.title}"
    assert_email(email, student.email, subject, "mentor_finished_discussion")
  end

  test "student_replied_to_discussion" do
    student = create :user, handle: "handle-6b48cf20"
    mentor = create :user, handle: "handle-84a8e4a1"
    solution = create :practice_solution, user: student
    exercise = solution.exercise
    discussion = create :mentor_discussion, mentor:, solution:, uuid: "d699426e31ca4ceaa953a9d3007526b0"
    discussion_post = create(:mentor_discussion_post, author: student, discussion:)
    notification = create :student_replied_to_discussion_notification,
      status: :unread, user: mentor, params: { discussion_post: }

    email = NotificationsMailer.with(notification:).student_replied_to_discussion
    subject = "[Mentoring] #{student.handle} has commented in your discussion on #{exercise.track.title}/#{exercise.title}"
    assert_email(email, mentor.email, subject, "student_replied_to_discussion")
  end

  test "student_finished_discussion" do
    student = create :user, handle: "handle-6b48cf20"
    mentor = create :user, handle: "handle-84a8e4a1"
    solution = create :practice_solution, user: student
    exercise = solution.exercise
    discussion = create :mentor_discussion, mentor:, solution:, uuid: "d699426e31ca4ceaa953a9d3007526b0"
    notification = create :student_finished_discussion_notification,
      status: :unread, user: mentor, params: { discussion: }

    email = NotificationsMailer.with(notification:).student_finished_discussion
    subject = "[Mentoring] #{student.handle} has ended your discussion on #{exercise.track.title}/#{exercise.title}"
    assert_email(email, mentor.email, subject, "student_finished_discussion")
  end

  test "acquired_badge" do
    user = create :user, handle: "someone-cool"
    acquired_badge = create(:user_acquired_badge, user:)
    notification = create :acquired_badge_notification,
      status: :email_only, user:, params: { user_acquired_badge: acquired_badge }

    email = NotificationsMailer.with(notification:).acquired_badge
    html = (email.html_part || email).body.to_s
    assert_includes CGI.unescapeHTML(html), "Congratulations! You've unlocked a new badge at Exercism."
  end

  test "automated_feedback_added" do
    user = create :user, handle: "handle-6b48cf20"
    track = create :track, title: "Ruby"
    exercise = create(:concept_exercise, title: "Lasagna", track:)
    solution = create(:concept_solution, exercise:, user:)
    iteration = create :iteration, solution:, idx: 1
    representation = create(:exercise_representation, :with_feedback, feedback_type: :actionable, exercise:)

    notification = create :automated_feedback_added_notification,
      status: :unread, user:, params: { representation:, iteration: }

    email = NotificationsMailer.with(notification:).automated_feedback_added
    subject = "There's new feedback on your solution to Ruby/Lasagna"
    assert_email(email, user.email, subject, "automated_feedback_added")
  end

  test "conversation_message" do
    alice = create :user, handle: "handle-6b48cf20"
    bob = create :user, handle: "handle-84a8e4a1"
    conversation = create :conversation, users: [alice, bob]
    message = create :conversation_message, conversation:, user: bob, content_markdown: "Hello **Alice**"
    notification = create :conversation_message_notification, status: :email_only, user: alice,
      params: { message_id: message.id, conversation_id: conversation.id, sender_handle: bob.handle }

    email = NotificationsMailer.with(notification:).conversation_message
    subject = "handle-84a8e4a1 sent you a message on Exercism"
    assert_email(email, alice.email, subject, "conversation_message")
    assert_includes email.html_part.body.to_s, "https://test.exercism.org/messages/#{conversation.id}"
  end

  test "conversation_message sends nothing once the message is deleted" do
    alice = create :user
    message = create :conversation_message
    notification = create :conversation_message_notification, status: :email_only, user: alice,
      params: { message_id: message.id, conversation_id: message.conversation_id, sender_handle: message.user.handle }
    message.destroy!

    assert_no_emails do
      NotificationsMailer.with(notification:).conversation_message.deliver_now
    end
  end
end
