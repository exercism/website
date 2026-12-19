require 'test_helper'

class Submission::Representation::InitTest < ActiveSupport::TestCase
  test "uses generic representer if the track doesn't have one" do
    submission = create :submission
    submission.track.stubs(has_representer?: false)

    Submission::Representation::GenerateBasic.expects(:defer).with(submission)

    Submission::Representation::Init.(submission)
    assert_equal 'queued', submission.representation_status
  end

  test "calls to publish_message" do
    solution = create :concept_solution
    submission = create(:submission, solution:)
    create :submission_file, submission:, filename: "log_line_parser.rb" # Override old file
    create :submission_file, submission:, filename: "subdir/new_file.rb" # Add new file
    create :submission_file, submission:, filename: "log_line_parser_test.rb" # Don't override tests
    create :submission_file, submission:, filename: "special$chars.rb" # Don't allow special chars
    create :submission_file, submission:, filename: ".meta/config.json" # Don't allow meta

    job_id = SecureRandom.compact_uuid
    SecureRandom.expects(:compact_uuid).returns(job_id)
    efs_dir = "#{Exercism.config.efs_tooling_jobs_mount_point}/#{Time.current.utc.strftime('%Y/%m/%d')}/#{job_id}"

    Exercism::ToolingJob.expects(:create!).with(
      job_id,
      :representer,
      submission.uuid,
      efs_dir,
      solution.track.slug,
      solution.exercise.slug,
      run_in_background: false,
      source: {
        submission_efs_root: efs_dir,
        submission_filepaths: ["log_line_parser.rb", "subdir/new_file.rb"],
        exercise_git_repo: solution.track.slug,
        exercise_git_sha: solution.git_sha,
        exercise_git_dir: "exercises/concept/strings",
        exercise_filepaths: [".meta/config.json", ".meta/design.md", ".meta/exemplar.rb", "log_line_parser_test.rb"]
      },
      context: {}
    )
    Submission::Representation::Init.(submission)
    assert_equal 'queued', submission.representation_status
  end

  test "calls to publish_message honours arguments" do
    skip # TODO: Fix issue with fake git sha

    solution = create :concept_solution
    submission = create(:submission, solution:)
    create :submission_file, submission:, filename: "log_line_parser.rb" # Override old file
    create :submission_file, submission:, filename: "subdir/new_file.rb" # Add new file
    create :submission_file, submission:, filename: "log_line_parser_test.rb" # Don't override tests
    create :submission_file, submission:, filename: "special$chars.rb" # Don't allow special chars
    create :submission_file, submission:, filename: ".meta/config.json" # Don't allow meta

    job_id = SecureRandom.compact_uuid
    SecureRandom.expects(:compact_uuid).returns(job_id)
    efs_dir = "#{Exercism.config.efs_tooling_jobs_mount_point}/#{Time.current.utc.strftime('%Y/%m/%d')}/#{job_id}"

    Exercism::ToolingJob.expects(:create!).with(
      job_id,
      :representer,
      submission.uuid,
      efs_dir,
      solution.track.slug,
      solution.exercise.slug,
      run_in_background: true,
      source: {
        submission_efs_root: efs_dir,
        submission_filepaths: ["log_line_parser.rb", "subdir/new_file.rb"],
        exercise_git_repo: solution.track.slug,
        exercise_git_sha: "foobar",
        exercise_git_dir: "exercises/concept/strings",
        exercise_filepaths: [".meta/config.json", ".meta/design.md", ".meta/exemplar.rb", "log_line_parser_test.rb"]
      },
      context: {}
    )
    Submission::Representation::Init.(submission, type: :exercise, git_sha: "foobar", run_in_background: true)
    assert_equal 'not_queued', submission.representation_status
  end

  test "calls to publish_message for exercise with editor files" do
    exercise = create :practice_exercise, slug: 'isogram'
    solution = create(:practice_solution, exercise:)
    submission = create(:submission, solution:)
    create :submission_file, submission:, filename: "isogram.rb" # Override old file
    create :submission_file, submission:, filename: "subdir/new_file.rb" # Add new file
    create :submission_file, submission:, filename: "isogram_test.rb" # Don't override tests
    create :submission_file, submission:, filename: "special$chars.rb" # Don't allow special chars
    create :submission_file, submission:, filename: ".meta/config.json" # Don't allow meta

    job_id = SecureRandom.compact_uuid
    SecureRandom.expects(:compact_uuid).returns(job_id)
    efs_dir = "#{Exercism.config.efs_tooling_jobs_mount_point}/#{Time.current.utc.strftime('%Y/%m/%d')}/#{job_id}"
    Exercism::ToolingJob.expects(:create!).with(
      job_id,
      :representer,
      submission.uuid,
      efs_dir,
      solution.track.slug,
      solution.exercise.slug,
      run_in_background: false,
      source: {
        submission_efs_root: efs_dir,
        submission_filepaths: ["isogram.rb", "subdir/new_file.rb"],
        exercise_git_repo: solution.track.slug,
        exercise_git_sha: solution.git_sha,
        exercise_git_dir: "exercises/practice/isogram",
        exercise_filepaths: [".meta/config.json", ".meta/example.rb", "helper.rb", "isogram_test.rb"]
      },
      context: {}
    )
    Submission::Representation::Init.(submission)
    assert_equal 'queued', submission.representation_status
  end

  test "a rerun doesn't change the submission's status" do
    submission = create :submission, representation_status: :generated

    ToolingJob::Create.expects(:call).with(
      submission, :representer, git_sha: "foobar", run_in_background: true, context: { reason: :rerun }
    )

    Submission::Representation::Init.(submission, type: :rerun, git_sha: "foobar", run_in_background: true)
    assert submission.reload.representation_generated?
  end

  test "a rerun on a track without its own representer runs straight away" do
    submission = create :submission
    submission.track.stubs(has_representer?: false)

    Submission::Representation::GenerateBasic.expects(:call).with(submission, git_sha: "foobar", reason: :rerun)

    Submission::Representation::Init.(submission, type: :rerun, git_sha: "foobar")
    assert submission.reload.representation_not_queued?
  end

  test "uses Rosetta if the track is on the list" do
    submission = create_rosetta_submission

    ToolingJob::Create.expects(:call).never
    Submission::Representation::GenerateBasic.expects(:defer).never
    Submission::Representation::Generate.expects(:defer).with(submission, submission.git_sha, reason: nil)

    Submission::Representation::Init.(submission)
    assert_equal 'queued', submission.representation_status
  end

  test "doesn't use Rosetta if the track isn't on the list" do
    submission = create :submission, solution: create(:practice_solution, track: create(:track, slug: "ruby"))

    Submission::Representation::Generate.expects(:defer).never
    ToolingJob::Create.expects(:call).with(
      submission, :representer, git_sha: submission.git_sha, run_in_background: false, context: {}
    )

    Submission::Representation::Init.(submission)
  end

  test "only tracks without a working representer use Rosetta" do
    own_representer_slugs = %w[
      clojure common-lisp cpp crystal csharp elixir elm fsharp gdscript go
      java javascript php python raku ruby rust typescript wasm wren
    ]

    assert_empty Submission::Representation::Init::ROSETTA_TRACK_SLUGS & own_representer_slugs
    assert create(:track, slug: "bash").rosetta_representations?
  end

  test "a rerun represents a submission that was left queued" do
    track = create :track, slug: "bash", has_representer: false, has_analyzer: false
    exercise = create(:practice_exercise, track:)
    submission = create :submission, solution: create(:practice_solution, exercise:), representation_status: :queued
    create(:submission_file, submission:)
    create(:iteration, submission:)
    stub_rosetta!(representation: { representation: "ast", mapping: {}, version: 2 })

    Submission::Representation::RerunForTrack.(track)
    perform_enqueued_jobs_until_empty

    assert submission.reload.representation_generated?
    assert_equal "ast", submission.exercise_representation.ast
  end

  test "honours arguments when using Rosetta" do
    submission = create_rosetta_submission

    Submission::Representation::Generate::InBackground.expects(:defer).with(submission, "foobar", reason: :update)

    Submission::Representation::Init.(submission, type: :exercise, git_sha: "foobar", run_in_background: true)
    assert_equal 'not_queued', submission.representation_status
  end

  test "a rerun with Rosetta runs straight away" do
    submission = create_rosetta_submission

    Submission::Representation::Generate::InBackground.expects(:call).with(submission, "foobar", reason: :rerun)

    Submission::Representation::Init.(submission, type: :rerun, git_sha: "foobar", run_in_background: true)
    assert_equal 'not_queued', submission.representation_status
  end

  test "keeps the result of a Rosetta job that runs straight away" do
    submission = create_rosetta_submission
    create(:submission_file, submission:)
    stub_rosetta!(representation: { representation: "ast", mapping: {}, version: 2 })

    perform_enqueued_jobs do
      Submission::Representation::Init.(submission)
    end

    assert submission.reload.representation_generated?
  end

  private
  def create_rosetta_submission
    Track.any_instance.stubs(rosetta_representations?: true)
    create :submission, solution: create(:practice_solution, track: create(:track, slug: "bash"))
  end
end
