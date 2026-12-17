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

  test "automated_feedback_added with essential feedback" do
    user = create :user, handle: "handle-6b48cf20"
    track = create :track, title: "Ruby"
    exercise = create(:concept_exercise, title: "Lasagna", track:)
    solution = create(:concept_solution, exercise:, user:)
    iteration = create :iteration, solution:, idx: 1
    representation = create(:exercise_representation, :with_feedback, feedback_type: :essential, exercise:)

    notification = create :automated_feedback_added_notification,
      status: :unread, user:, params: { representation:, iteration: }

    email = NotificationsMailer.with(notification:).automated_feedback_added
    subject = "There's new feedback on your solution to Ruby/Lasagna"
    assert_email(email, user.email, subject, "automated_feedback_added_essential")
  end

  test "adds one-click unsubscribe headers for the email's preference" do
    user = create :user
    acquired_badge = create(:user_acquired_badge, user:)
    notification = create :acquired_badge_notification,
      status: :email_only, user:, params: { user_acquired_badge: acquired_badge }

    email = NotificationsMailer.with(notification:).acquired_badge
    email.deliver_now

    token = user.communication_preferences.token
    expected = "<https://test.exercism.org/api/v2/unsubscribe?key=email_on_acquired_badge_notification&token=#{token}>"
    assert_equal expected, email["List-Unsubscribe"].value
    assert_equal "List-Unsubscribe=One-Click", email["List-Unsubscribe-Post"].value
  end

  %w[joined_exercism onboarding_product onboarding_community onboarding_insiders].each do |type|
    test "#{type} offers an unsubscribe from onboarding emails" do
      user = create :user
      notification = "User::Notifications::#{type.camelize}Notification".constantize.create!(user:)

      email = NotificationsMailer.with(notification:).send(type)
      email.deliver_now

      token = user.communication_preferences.token
      url = "https://test.exercism.org/unsubscribe?key=receive_onboarding_emails&token=#{token}"
      assert_includes CGI.unescapeHTML(email.html_part.body.to_s), url
      assert_includes email.text_part.body.to_s, url

      expected = "<https://test.exercism.org/api/v2/unsubscribe?key=receive_onboarding_emails&token=#{token}>"
      assert_equal expected, email["List-Unsubscribe"].value
      assert_equal "List-Unsubscribe=One-Click", email["List-Unsubscribe-Post"].value
    end
  end

  test "the plain-text footer shows its links and text as written" do
    user = create :user
    acquired_badge = create(:user_acquired_badge, user:)
    notification = create :acquired_badge_notification,
      status: :email_only, user:, params: { user_acquired_badge: acquired_badge }

    text = NotificationsMailer.with(notification:).acquired_badge.text_part.body.to_s

    token = user.communication_preferences.token
    url = "https://test.exercism.org/unsubscribe?key=email_on_acquired_badge_notification&token=#{token}"
    assert_includes text, "Unsubscribe from this email: #{url}"
    assert_includes text, "You received this email because you've signed up to Exercism"
  end

  test "adds no unsubscribe headers to emails without a preference" do
    user = create :user
    notification = create(:eligible_for_insiders_notification, user:)

    email = NotificationsMailer.with(notification:).eligible_for_insiders
    email.deliver_now

    assert_nil email["List-Unsubscribe"]
    assert_nil email["List-Unsubscribe-Post"]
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

  test "conversation_message hides spoilers and details blocks" do
    alice = create :user
    content_markdown = "See [the docs](https://example.com/docs). The answer is [spoiler]forty-two[/spoiler].\n\n" \
                       "<details><summary>Hint</summary>\n\nuse a loop\n\n</details>"
    message = create(:conversation_message, content_markdown:)
    notification = create :conversation_message_notification, status: :email_only, user: alice,
      params: { message_id: message.id, conversation_id: message.conversation_id, sender_handle: message.user.handle }

    email = NotificationsMailer.with(notification:).conversation_message
    email.deliver_now

    html = email.html_part.body.to_s
    assert_includes html, "<em>(spoiler hidden, view it on Exercism)</em>"
    text = email.text_part.body.to_s
    assert_includes text, "See the docs (https://example.com/docs). The answer is (spoiler hidden, view it on Exercism)."
    [html, text].each do |body|
      refute_includes body, "forty-two"
      refute_includes body, "Hint"
      refute_includes body, "use a loop"
    end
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
