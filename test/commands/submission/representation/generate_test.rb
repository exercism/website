require 'test_helper'

class Submission::Representation::GenerateTest < ActiveSupport::TestCase
  test "asks Rosetta for a representation of the valid files" do
    solution = create :concept_solution
    submission = create(:submission, solution:)
    create :submission_file, submission:, filename: "log_line_parser.rb", content: "class LogLineParser\nend"
    create :submission_file, submission:, filename: "subdir/new_file.rb", content: "new file"
    create :submission_file, submission:, filename: "log_line_parser_test.rb", content: "Don't override tests"
    create :submission_file, submission:, filename: ".meta/config.json", content: "Don't allow meta"
    stub_representation!

    Submission::Representation::Generate.(submission, submission.git_sha)

    assert_requested :post, Exercism.config.rosetta_url, body: {
      track_slug: solution.track.slug,
      exercise_slug: solution.exercise.slug,
      outputs: ["representation"],
      solution_files: {
        "log_line_parser.rb" => "class LogLineParser\nend",
        "subdir/new_file.rb" => "new file"
      },
      exercise_files: {}
    }
  end

  test "stores the representation" do
    ast = "here(lives(an(ast)))"
    ast_digest = Submission::Representation.digest_ast(ast)
    mapping = { 'PLACEHOLDER_1' => 'two_fer' }
    submission = create_submission(tests_status: :passed)
    iteration = create(:iteration, submission:)
    stub_representation!(representation: ast, mapping:, version: 3)

    IterationChannel.expects(:broadcast!).with(iteration)
    SubmissionChannel.expects(:broadcast!).with(submission)
    Submission::Representation::Generate.(submission, submission.git_sha)

    assert submission.reload.representation_generated?

    submission_representation = submission.submission_representation
    assert submission_representation.tooling_job_id.start_with?("rosetta-")
    assert_equal 200, submission_representation.ops_status
    assert_equal ast_digest, submission_representation.ast_digest

    exercise_representation = submission.exercise_representation
    assert_equal ast, exercise_representation.ast
    assert_equal mapping, exercise_representation.mapping
    assert_equal 3, exercise_representation.representer_version
    assert_equal 1, exercise_representation.exercise_version
  end

  test "uses the exercise version at the git sha" do
    exercise = create :practice_exercise, slug: "space-age"
    submission = create_submission(solution: create(:practice_solution, exercise:))
    stub_representation!

    Submission::Representation::Generate.(submission, "8b874172f74acad07ca880c71814a85eb883e2d7")
    assert_equal 1, Exercise::Representation.last.exercise_version

    Submission::Representation::Generate.(submission, "9f9d8f5bdac4411d0497af0f393ae76f2ab33a97")
    assert_equal 2, Exercise::Representation.last.exercise_version
  end

  test "an update only changes the exercise representation" do
    submission = create_submission
    stub_representation!(representation: "my ast")

    Submission::Representation::Generate.(submission, submission.git_sha, reason: :update)

    assert_equal "my ast", Exercise::Representation.last.ast
    assert submission.reload.representation_not_queued?
    assert_nil submission.submission_representation
  end

  test "marks the submission as unrepresentable and reports the error when Rosetta can't represent it" do
    submission = create_submission(representation_status: :queued)
    error = { "type" => "parse_error", "message" => "The code has a syntax error", "file" => "bob.rb", "line" => 1, "column" => 1 }
    stub_rosetta!(representation: { version: 2, error: })

    Sentry.expects(:capture_message).with("Rosetta representation for ruby: parse_error", has_entries(extra: { error: }))
    SubmissionChannel.expects(:broadcast!).with(submission)
    Submission::Representation::Generate.(submission, submission.git_sha)

    assert submission.reload.representation_unrepresentable?
    assert_nil submission.submission_representation
    assert_equal 0, Exercise::Representation.count
  end

  test "marks a submission without valid files as unrepresentable" do
    submission = create :submission

    Submission::Representation::Generate.(submission, submission.git_sha)

    assert_not_requested :post, Exercism.config.rosetta_url
    assert submission.reload.representation_unrepresentable?
  end

  test "marks the submission as exceptioned when Rosetta rejects the request" do
    submission = create_submission
    stub_request(:post, Exercism.config.rosetta_url).to_return(status: 400)

    Sentry.expects(:capture_exception).once
    Submission::Representation::Generate.(submission, submission.git_sha)

    assert submission.reload.representation_exceptioned?
    assert submission.submission_representation.ops_errored?
  end

  test "a failed update leaves the submission alone" do
    submission = create_submission(representation_status: :generated)

    stub_rosetta!(representation: { version: 2, error: { type: "too_deep" } })
    Submission::Representation::Generate.(submission, submission.git_sha, reason: :update)
    assert submission.reload.representation_generated?

    stub_request(:post, Exercism.config.rosetta_url).to_return(status: 400)
    Submission::Representation::Generate.(submission, submission.git_sha, reason: :update)
    assert submission.reload.representation_generated?
    assert_nil submission.submission_representation
  end

  [502, 503, 504].each do |status|
    test "requeues on a #{status}" do
      submission = create_submission
      stub_request(:post, Exercism.config.rosetta_url).to_return(status:)

      assert_requeues(Submission::Representation::Generate, submission)
    end
  end

  test "requeues on a timeout" do
    submission = create_submission
    stub_request(:post, Exercism.config.rosetta_url).to_timeout

    assert_requeues(Submission::Representation::Generate, submission)
  end

  [Errno::ECONNREFUSED, Errno::ECONNRESET, Errno::EHOSTUNREACH, SocketError, EOFError, OpenSSL::SSL::SSLError].each do |error|
    test "requeues on #{error}" do
      submission = create_submission
      stub_request(:post, Exercism.config.rosetta_url).to_raise(error)

      assert_requeues(Submission::Representation::Generate, submission)
    end
  end

  test "requeues background jobs in the background" do
    submission = create_submission
    stub_request(:post, Exercism.config.rosetta_url).to_return(status: 503)

    assert_equal :background, Submission::Representation::Generate::InBackground.active_job_queue
    assert_requeues(Submission::Representation::Generate::InBackground, submission)
  end

  test "marks as exceptioned and raises once the retries run out" do
    submission = create_submission
    stub_request(:post, Exercism.config.rosetta_url).to_timeout

    assert_raises Submission::Representation::Generate::RosettaTemporarilyUnavailable do
      Submission::Representation::Generate.(submission, submission.git_sha, retries_count: 3)
    end

    assert submission.reload.representation_exceptioned?
  end

  private
  def create_submission(**attributes)
    create(:submission, **attributes).tap { |submission| create(:submission_file, submission:) }
  end

  def stub_representation!(representation: "some representation", mapping: {}, version: 2)
    stub_rosetta!(representation: { representation:, mapping:, version: })
  end

  def assert_requeues(command, submission)
    command.expects(:defer).with do |sub, git_sha, reason:, retries_count:, wait:|
      sub == submission && git_sha == submission.git_sha && reason.nil? && retries_count == 1 && wait.between?(30, 90)
    end

    command.(submission, submission.git_sha)

    assert_nil submission.reload.submission_representation
  end
end
