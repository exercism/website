require "test_helper"

class Submission::Representation::ProcessFailedRerunTest < ActiveSupport::TestCase
  setup do
    @track = create :track, has_analyzer: false
  end

  Submission.representation_statuses.except("queued").each_key do |status|
    test "leaves a #{status} submission with a representation alone" do
      submission = create(:submission, track: @track, representation_status: status)
      represent!(submission)

      Submission::Representation::ProcessFailedRerun.(submission, submission.git_sha, :exceptioned)

      assert_equal status, submission.reload.representation_status
    end
  end

  test "frees a queued submission with a representation" do
    submission = create(:submission, track: @track, representation_status: :queued)
    represent!(submission)

    Submission::Representation::ProcessFailedRerun.(submission, submission.git_sha, :exceptioned)

    assert submission.reload.representation_generated?
  end

  test "sets the result on a submission without a representation" do
    submission = create(:submission, track: @track, representation_status: :queued)

    Submission::Representation::ProcessFailedRerun.(submission, submission.git_sha, :exceptioned)

    assert submission.reload.representation_exceptioned?
  end

  test "leaves a generated submission alone, even if its representation can't be found" do
    submission = create(:submission, track: @track, representation_status: :generated)

    Submission::Representation::ProcessFailedRerun.(submission, submission.git_sha, :exceptioned)

    assert submission.reload.representation_generated?
  end

  test "leaves the submission alone if the run was for another exercise version" do
    submission = create(:submission, track: @track, representation_status: :queued)

    Submission::Representation::ProcessFailedRerun.(submission, "another sha", :exceptioned)

    assert submission.reload.representation_queued?
  end

  private
  def represent!(submission)
    create(:submission_representation, submission:, ast: "ast")
    create(:exercise_representation, exercise: submission.exercise, ast: "ast")
  end
end
