require "test_helper"

# These tests run every job. Only the request to Rosetta is faked. It uses each
# submission's filename to decide what to return.
class Submission::Representation::RerunForTrackWithRosettaTest < ActiveSupport::TestCase
  setup do
    Track.any_instance.stubs(rosetta_representations?: true)
    Submission::File.any_instance.stubs(:content).returns("some code")
    @track = create :track, has_representer: false, has_analyzer: false
    @exercise = create :practice_exercise, track: @track
    stub_request(:post, Exercism.config.rosetta_url).to_return { |request| fake_response(JSON.parse(request.body)) }
  end

  test "groups old and new solutions, with their feedback" do
    old = create_old_representation("basic 1", :with_feedback)
    create_old_representation("basic 2")
    submissions = [
      create_submission("basic 1", file: "new.txt"),
      create_submission("basic 2", file: "new.txt"),
      create_submission(nil, file: "new.txt", status: :queued)
    ]

    rerun!

    new = submissions.first.reload.exercise_representation
    assert_equal "new.txt", new.ast
    assert_equal 2, new.representer_version
    assert_equal old.feedback_author, new.feedback_author
    assert_equal 3, new.num_submissions
    submissions.each do |submission|
      assert_equal new, submission.reload.exercise_representation
      assert submission.representation_generated?
    end
  end

  test "a solution that Rosetta can't represent keeps what it has" do
    old = create_old_representation("basic", :with_feedback)
    submissions = %w[unrepresentable.txt rejected.txt unavailable.txt].map { |file| create_submission("basic", file:) }
    before = submissions.map { |submission| state(submission) }

    rerun!

    assert_equal(before, submissions.map { |submission| state(submission) })
    assert_equal [old], Exercise::Representation.all
  end

  test "a solution without a representation gets the same result as from a normal run" do
    unrepresentable = create_submission(nil, file: "unrepresentable.txt", status: :queued)
    rejected = create_submission(nil, file: "rejected.txt", status: :queued)

    rerun!

    assert unrepresentable.reload.representation_unrepresentable?
    assert rejected.reload.representation_exceptioned?
  end

  [true, false].each do |has_analyzer|
    test "never makes a submission that Rosetta can't represent pending (analyzer: #{has_analyzer})" do
      @track.update!(has_analyzer:)
      statuses = Submission.representation_statuses.keys.product(Submission.analysis_statuses.keys, [nil, "basic"])
      submissions = statuses.to_h do |representation_status, analysis_status, old_ast|
        submission = create_submission(old_ast, file: "unrepresentable.txt", status: representation_status)
        submission.update!(analysis_status:)
        [[representation_status, analysis_status, old_ast], submission]
      end
      pending_before = submissions.transform_values { |submission| pending?(submission) }

      rerun!

      submissions.each do |statuses, submission|
        pending = pending?(submission)
        refute pending, statuses.inspect unless pending_before[statuses]
        assert_equal has_analyzer && statuses.second == "queued", pending, statuses.inspect if statuses.first == "queued"
      end
    end
  end

  test "keeps trying if it can't connect to Rosetta" do
    submission = create_submission("basic", file: "new.txt")
    stub_request(:post, Exercism.config.rosetta_url).to_raise(Errno::ECONNREFUSED).then.
      to_return { |request| fake_response(JSON.parse(request.body)) }

    rerun!

    assert_equal "new.txt", submission.reload.exercise_representation.ast
  end

  test "makes one request for each iteration, and changes nothing the second time" do
    create_old_representation("basic", :with_feedback)
    3.times { create_submission("basic", file: "new.txt") }
    create_submission("basic", file: "unrepresentable.txt")

    assert_no_difference(-> { User::Notification.count }) { rerun! }

    assert_requested :post, Exercism.config.rosetta_url, times: 4
    before = everything

    rerun!

    assert_requested :post, Exercism.config.rosetta_url, times: 8
    assert_equal before, everything
  end

  private
  def fake_response(request)
    name = request["solution_files"].keys.first
    error = { representation: { version: 2, error: { type: "parse_error" } } }

    case name
    when "rejected.txt" then { status: 400 }
    when "unavailable.txt" then { status: 503 }
    when "unrepresentable.txt" then { status: 200, body: error.to_json }
    else { status: 200, body: { representation: { representation: name, mapping: {}, version: 2 } }.to_json }
    end
  end

  def create_old_representation(ast, *traits)
    source_submission = create(:submission, solution: create(:practice_solution, exercise: @exercise))
    create(:exercise_representation, *traits, exercise: @exercise, ast:, source_submission:, representer_version: 0)
  end

  def create_submission(old_ast, file:, status: :generated)
    submission = create(:submission, solution: create(:practice_solution, :completed, exercise: @exercise),
      representation_status: status, tests_status: :passed)
    create(:submission_file, submission:, filename: file, content: nil)
    create(:submission_representation, submission:, ast: old_ast) if old_ast
    create(:iteration, submission:)
    submission
  end

  def rerun!
    clear_enqueued_jobs
    Submission::Representation::RerunForTrack.(@track)

    # Once Rosetta has been unavailable for too long, the last retry raises
    begin
      perform_enqueued_jobs_until_empty
    rescue Submission::Representation::Generate::RosettaTemporarilyUnavailable
      clear_enqueued_jobs
    end
  end

  def pending?(submission) = Submission.find(submission.id).iteration.status.analyzing?

  def state(submission)
    submission.reload
    [submission.attributes, submission.submission_representation, submission.representer_feedback]
  end

  def everything
    [Exercise::Representation, Submission::Representation, Submission, Solution].map do |model|
      model.order(:id).map(&:attributes)
    end
  end
end
