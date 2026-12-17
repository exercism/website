require "test_helper"

class Exercise::Representation::SubmitFeedbackTest < ActiveSupport::TestCase
  test "adds feedback" do
    mentor = create :user
    representation = create :exercise_representation
    feedback_markdown = 'Try _this_'
    feedback_type = :actionable

    freeze_time do
      Exercise::Representation::SubmitFeedback.(mentor, representation, feedback_markdown, feedback_type)

      representation.reload
      assert_equal feedback_markdown, representation.feedback_markdown
      assert_equal feedback_type, representation.feedback_type
      assert_equal mentor, representation.feedback_author
      assert_nil representation.feedback_editor
      assert_equal Time.now.utc, representation.feedback_added_at
    end
  end

  test "adding feedback awards automation feedback author reputation token" do
    mentor = create :user
    representation = create :exercise_representation
    feedback_markdown = 'Try _this_'
    feedback_type = :actionable

    # Sanity check
    refute User::ReputationTokens::AutomationFeedbackAuthorToken.where(user: mentor).exists?
    refute User::ReputationTokens::AutomationFeedbackEditorToken.where(user: mentor).exists?

    perform_enqueued_jobs do
      Exercise::Representation::SubmitFeedback.(mentor, representation, feedback_markdown, feedback_type)
    end

    assert User::ReputationTokens::AutomationFeedbackAuthorToken.where(user: mentor).exists?
    refute User::ReputationTokens::AutomationFeedbackEditorToken.where(user: mentor).exists?
  end

  %i[essential actionable non_actionable celebratory].each do |feedback_type|
    test "adding #{feedback_type} feedback sends notifications" do
      mentor = create :user
      representation = create :exercise_representation

      Exercise::Representation::SendNewFeedbackNotifications.expects(:defer).with(representation).once

      Exercise::Representation::SubmitFeedback.(mentor, representation, 'Try this', feedback_type)
    end
  end

  test "updates feedback" do
    author = create :user
    editor = create :user
    feedback_markdown = 'Try _this_'
    feedback_type = :actionable
    feedback_added_at = Time.zone.now - 2.minutes
    representation = create(:exercise_representation, feedback_author: author, feedback_markdown:,
      feedback_type:, feedback_added_at:)

    Exercise::Representation::SubmitFeedback.(editor, representation, feedback_markdown, feedback_type)

    representation.reload
    assert_equal feedback_markdown, representation.feedback_markdown
    assert_equal feedback_type, representation.feedback_type
    assert_equal author, representation.feedback_author
    assert_equal editor, representation.feedback_editor
    assert_equal feedback_added_at, representation.feedback_added_at
  end

  test "updating feedback awards automation feedback editor reputation token" do
    editor = create :user
    author = create :user
    feedback_markdown = 'Try _this_'
    feedback_type = :actionable
    representation = create(:exercise_representation, feedback_author: author, feedback_markdown:,
      feedback_type:)

    # Sanity check
    refute User::ReputationTokens::AutomationFeedbackAuthorToken.where(user: editor).exists?
    refute User::ReputationTokens::AutomationFeedbackEditorToken.where(user: editor).exists?

    perform_enqueued_jobs do
      Exercise::Representation::SubmitFeedback.(editor, representation, feedback_markdown, feedback_type)
    end

    assert User::ReputationTokens::AutomationFeedbackEditorToken.where(user: editor).exists?
    refute User::ReputationTokens::AutomationFeedbackAuthorToken.where(user: editor).exists?
    refute User::ReputationTokens::AutomationFeedbackEditorToken.where(user: author).exists?
  end

  test "updating feedback does not award automation feedback editor reputation token if user is author" do
    mentor = create :user
    feedback_markdown = 'Try _this_'
    feedback_type = :actionable
    representation = create(:exercise_representation, feedback_author: mentor, feedback_markdown:,
      feedback_type:)

    # Sanity check
    refute User::ReputationTokens::AutomationFeedbackEditorToken.where(user: mentor).exists?

    perform_enqueued_jobs do
      Exercise::Representation::SubmitFeedback.(mentor, representation, feedback_markdown, feedback_type)
    end

    refute User::ReputationTokens::AutomationFeedbackEditorToken.where(user: mentor).exists?
  end

  %i[essential actionable non_actionable celebratory].each do |feedback_type|
    test "updating #{feedback_type} feedback does notifications" do
      mentor = create :user
      representation = create(:exercise_representation, feedback_author: mentor, feedback_markdown: 'Try this',
        feedback_type:)

      Exercise::Representation::SendNewFeedbackNotifications.expects(:defer).with(representation).never

      Exercise::Representation::SubmitFeedback.(mentor, representation, 'No, try that', feedback_type)
    end
  end

  test "submitting another mentor's draft keeps the draft's author" do
    author = create :user
    mentor = create :user
    representation = create :exercise_representation, draft_feedback_author: author,
      draft_feedback_markdown: 'Try _this_', draft_feedback_type: :actionable

    freeze_time do
      Exercise::Representation::SubmitFeedback.(mentor, representation, 'Try _that_', :essential)

      representation.reload
      assert_equal 'Try _that_', representation.feedback_markdown
      assert_equal :essential, representation.feedback_type
      assert_equal author, representation.feedback_author
      assert_equal mentor, representation.feedback_editor
      assert_equal Time.now.utc, representation.feedback_added_at
    end
  end

  test "submitting another mentor's draft awards the submitting mentor an editor reputation token" do
    author = create :user
    mentor = create :user
    representation = create :exercise_representation, draft_feedback_author: author,
      draft_feedback_markdown: 'Try _this_', draft_feedback_type: :actionable

    perform_enqueued_jobs do
      Exercise::Representation::SubmitFeedback.(mentor, representation, 'Try _this_', :actionable)
    end

    assert User::ReputationTokens::AutomationFeedbackEditorToken.where(user: mentor).exists?
    refute User::ReputationTokens::AutomationFeedbackAuthorToken.where(user: mentor).exists?
    refute User::ReputationToken.where(user: author).exists?
  end

  test "submitting a draft from a deleted account keeps the ghost user as the author" do
    ghost = create :user, :ghost
    mentor = create :user
    representation = create :exercise_representation, draft_feedback_author: ghost,
      draft_feedback_markdown: 'Try _this_', draft_feedback_type: :actionable

    Exercise::Representation::SubmitFeedback.(mentor, representation, 'Try _this_', :actionable)

    representation.reload
    assert_equal ghost, representation.feedback_author
    assert_equal mentor, representation.feedback_editor
  end

  test "submitting your own draft adds feedback as its author" do
    mentor = create :user
    representation = create :exercise_representation, draft_feedback_author: mentor,
      draft_feedback_markdown: 'Try _this_', draft_feedback_type: :actionable

    perform_enqueued_jobs do
      Exercise::Representation::SubmitFeedback.(mentor, representation, 'Try _this_', :actionable)
    end

    representation.reload
    assert_equal mentor, representation.feedback_author
    assert_nil representation.feedback_editor
    assert User::ReputationTokens::AutomationFeedbackAuthorToken.where(user: mentor).exists?
    refute User::ReputationTokens::AutomationFeedbackEditorToken.where(user: mentor).exists?
  end

  %i[essential actionable non_actionable celebratory].each do |feedback_type|
    test "submitting another mentor's #{feedback_type} draft sends notifications" do
      representation = create :exercise_representation, draft_feedback_author: create(:user),
        draft_feedback_markdown: 'Try this', draft_feedback_type: feedback_type

      Exercise::Representation::SendNewFeedbackNotifications.expects(:defer).with(representation).once

      Exercise::Representation::SubmitFeedback.(create(:user), representation, 'Try this', feedback_type)
    end
  end
end
