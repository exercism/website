require 'test_helper'

class Submission::TestRunTest < ActiveSupport::TestCase
  test "ops_success?" do
    refute create(:submission_test_run, ops_status: 199).ops_success?
    assert create(:submission_test_run, ops_status: 200).ops_success?
    refute create(:submission_test_run, ops_status: 201).ops_success?
  end

  test "ops_errored?" do
    assert create(:submission_test_run, ops_status: 199).ops_errored?
    refute create(:submission_test_run, ops_status: 200).ops_errored?
    assert create(:submission_test_run, ops_status: 201).ops_errored?
  end

  test "override ops error if no status" do
    test_run = create(:submission_test_run, raw_results: {})
    assert_equal 400, test_run.ops_status
    assert test_run.ops_errored?
  end

  test "don't overide ops error for empty 512" do
    test_run = create(:submission_test_run, ops_status: 512, raw_results: {})
    assert_equal 512, test_run.ops_status
    assert test_run.ops_errored?
  end

  test "explodes raw_results" do
    version = 5
    status = "foobar"
    message = "some barfoo message"
    tests = [{ 'status' => 'pass' }]

    raw_results = {
      version:,
      status:,
      message:,
      tests:
    }
    tr = create(:submission_test_run, raw_results:)
    assert_equal status.to_sym, tr.status
    assert_equal message, tr.message
    assert_equal({ tests: %i[results_per_test task_ids], programs: [] }, tr.features)
    assert_equal 1, tr.test_results.size
  end

  test "status" do
    tr = create :submission_test_run, status: 'pass'
    assert_equal :pass, tr.status
    assert tr.passed?
    refute tr.errored?
    refute tr.failed?

    tr = create :submission_test_run, status: 'error'
    assert_equal :error, tr.status
    refute tr.passed?
    assert tr.errored?
    refute tr.failed?

    tr = create :submission_test_run, status: 'fail'
    assert_equal :fail, tr.status
    refute tr.passed?
    refute tr.errored?
    assert tr.failed?
  end

  test "test_results - version 1" do
    tr = create :submission_test_run, raw_results: {
      version: 1,
      status: 'fail',
      message: 'Test 2 failed'
    }
    assert_equal({ tests: [], programs: [] }, tr.features)
    assert_equal :fail, tr.status
    assert_equal 'Test 2 failed', tr.message
    assert_empty tr.test_results
  end

  test "test_results - version 2" do
    name = "some name"
    status = "some status"
    test_code = "some cmd"
    message = "some message"
    expected = "Some expected"
    output = "\e[31mHello\e[0m\e[34mWorld\e[0"

    tests = [{
      'name' => name,
      'status' => status,
      'test_code' => test_code,
      'message' => message,
      'expected' => expected,
      'output' => output
    }]

    tr = create :submission_test_run, raw_results: {
      version: 2,
      status: 'pass',
      tests:
    }
    assert_equal({ tests: %i[results_per_test], programs: [] }, tr.features)
    assert_equal :pass, tr.status
    assert_equal 1, tr.test_results.size
    result = tr.test_results.first

    test_as_hash = {
      name:,
      status: status.to_sym,
      test_code:,
      message:,
      message_html: message,
      expected:,
      output:,
      output_html: "<span style='color:#A00;'>Hello</span><span style='color:#00A;'>World</span>",
      task_id: nil
    }

    assert_equal test_as_hash, result.to_h
    assert_equal test_as_hash.to_json, result.to_json
    assert_equal test_as_hash, result.as_json(1, 2, 3) # Test with arbitary args
  end

  test "test_results - name is stringified" do
    name = { foo: 'bar' }
    tests = [{ 'name' => name }]

    tr = create :submission_test_run, raw_results: {
      version: 2,
      status: 'pass',
      tests:
    }
    expected = JSON.parse(JSON.generate(name)).to_s
    assert_equal expected, tr.test_results.first.to_h[:name]
  end

  test "test_results - version 3" do
    name = "some name"
    status = "some status"
    test_code = "some cmd"
    message = "some message"
    expected = "Some expected"
    output = "\e[31mHello\e[0m\e[34mWorld\e[0"
    task_id = 7

    tests = [{
      'name' => name,
      'status' => status,
      'test_code' => test_code,
      'message' => message,
      'expected' => expected,
      'output' => output,
      'task_id' => task_id
    }]

    tr = create :submission_test_run, raw_results: {
      version: 3,
      status: 'pass',
      tests:
    }
    assert_equal({ tests: %i[results_per_test task_ids], programs: [] }, tr.features)
    assert_equal :pass, tr.status
    assert_equal 1, tr.test_results.size
    result = tr.test_results.first

    test_as_hash = {
      name:,
      status: status.to_sym,
      test_code:,
      message:,
      message_html: message,
      expected:,
      output:,
      output_html: "<span style='color:#A00;'>Hello</span><span style='color:#00A;'>World</span>",
      task_id:
    }

    assert_equal test_as_hash, result.to_h
    assert_equal test_as_hash.to_json, result.to_json
    assert_equal test_as_hash, result.as_json(1, 2, 3) # Test with arbitary args
  end

  test "tooling_job" do
    submission = create :submission
    job = create_test_runner_job!(submission)
    Submission::TestRun::Process.(job)
    test_run = submission.test_run

    Exercism::ToolingJob.expects(:new).with(test_run.tooling_job_id, {}).returns(job)
    job.expects(:stdout)
    job.expects(:stderr)
    job.expects(:metadata)
    test_run.stdout
    test_run.stderr
    test_run.metadata
  end

  test "sets git sha and hash from submission" do
    submission = create :submission
    job = create_test_runner_job!(submission)
    Submission::TestRun::Process.(job)
    test_run = submission.test_run

    assert_equal submission.git_sha, test_run.git_sha
    assert_equal submission.git_important_files_hash, test_run.git_important_files_hash
  end

  test "correctly uses custom git_sha and important_files_hash" do
    old_sha = "e333c0137fd8faaf519bc606fb510f9d5411482c"
    old_hash = "a52dbbf7a75e7f883b717ad215bc0553ccd18694"

    ruby = create :track, slug: :ruby
    bob = create :practice_exercise, slug: :bob, track: ruby
    solution = create :practice_solution, exercise: bob
    submission = create(:submission, solution:)
    test_run = create(:submission_test_run, git_sha: old_sha, submission:)

    # Assert that the hash has been created from the old sha
    # which is different to the latest sha.
    assert_equal old_sha, test_run.git_sha
    assert_equal old_hash, test_run.git_important_files_hash
    refute_equal old_hash, bob.git_important_files_hash
  end

  test "a head run takes the exercise's hash, even if the files hash differently" do
    # The exercise kept this hash through a commit that didn't need tests re-running
    bob = create :practice_exercise, slug: :bob, git_important_files_hash: "kept-hash"
    solution = create :practice_solution, exercise: bob, git_sha: "old-sha"
    submission = create :submission, solution:, git_sha: "old-sha"

    test_run = create(:submission_test_run, git_sha: bob.git_sha, submission:)

    assert_equal "kept-hash", test_run.git_important_files_hash
    assert_equal test_run, submission.head_test_run
  end

  test "a submission's own run takes the submission's hash" do
    bob = create :practice_exercise, slug: :bob
    solution = create :practice_solution, exercise: bob
    submission = create :submission, solution:, git_important_files_hash: "kept-hash"
    bob.update_columns(git_sha: "e333c0137fd8faaf519bc606fb510f9d5411482c", git_important_files_hash: "newer-hash")

    test_run = create(:submission_test_run, submission:)

    assert_equal submission.git_sha, test_run.git_sha
    assert_equal "kept-hash", test_run.git_important_files_hash
    assert_equal test_run, submission.test_run
  end

  # TODO: - Add a test for if the raw_results is empty

  test "track: inferred from submission" do
    submission = create :submission
    test_run = create(:submission_test_run, submission:)

    assert_equal submission.track, test_run.track
  end

  test "features: read from the results" do
    features = { tests: %w[task_ids results_per_test stdout_per_test], programs: %w[stdout executed_lines] }
    tr = create(:submission_test_run, raw_results: { features:, status: :pass })
    assert_equal({ tests: %i[task_ids results_per_test stdout_per_test], programs: %i[stdout executed_lines] }, tr.features)
  end

  test "features: a missing group is empty" do
    tr = create(:submission_test_run, raw_results: { features: { tests: ['results_per_test'] }, version: 3, status: :pass })
    assert_equal({ tests: %i[results_per_test], programs: [] }, tr.features)
  end

  test "features: a value that is not an object gives no features" do
    [[], ['results_per_test'], 'results_per_test', nil].each do |features|
      tr = create(:submission_test_run, raw_results: { features:, version: 3, status: :pass })
      assert_equal({ tests: [], programs: [] }, tr.features)
    end
  end

  test "features: entries that are not strings are ignored" do
    features = { tests: ['task_ids', 7, { 'a' => 'b' }], programs: { 'a' => 'b' }, other: ['stdout'] }
    tr = create(:submission_test_run, raw_results: { features:, status: :pass })
    assert_equal({ tests: %i[task_ids], programs: [] }, tr.features)
  end

  test "features: mapped from the version" do
    assert_equal({ tests: [], programs: [] }, create(:submission_test_run, raw_results: { status: :pass }).features)
    assert_equal({ tests: [], programs: [] }, create(:submission_test_run, raw_results: { version: 0, status: :pass }).features)
    assert_equal({ tests: [], programs: [] }, create(:submission_test_run, raw_results: { version: 1, status: :pass }).features)
    assert_equal({ tests: %i[results_per_test], programs: [] },
      create(:submission_test_run, raw_results: { version: 2, status: :pass }).features)
    assert_equal({ tests: %i[results_per_test task_ids], programs: [] },
      create(:submission_test_run, raw_results: { version: 3, status: :pass }).features)
    assert_equal({ tests: %i[results_per_test task_ids], programs: [] },
      create(:submission_test_run, raw_results: { version: 4, status: :pass }).features)
  end

  test "features: handles version as array" do
    tr = create(:submission_test_run, raw_results: { version: [3], status: :pass })
    assert_equal({ tests: %i[results_per_test task_ids], programs: [] }, tr.features)
  end

  test "handles test result status as array" do
    tests = [{ 'name' => 'test1', 'status' => ['pass'] }]
    tr = create(:submission_test_run, raw_results: { version: 2, status: 'pass', tests: tests })
    assert_equal :pass, tr.test_results.first.to_h[:status]
  end

  test "handles test result status as hash" do
    tests = [{ 'name' => 'test1', 'status' => { 'value' => 'pass' } }]
    tr = create(:submission_test_run, raw_results: { version: 2, status: 'pass', tests: tests })
    assert_nil tr.test_results.first.to_h[:status]
  end

  test "handles test result message as array" do
    tests = [{ 'name' => 'test1', 'status' => 'fail', 'message' => ['Expected 1 but got 2'] }]
    tr = create(:submission_test_run, raw_results: { version: 2, status: 'fail', tests: tests })
    result = tr.test_results.first.to_h
    assert_equal 'Expected 1 but got 2', result[:message]
    assert_equal 'Expected 1 but got 2', result[:message_html]
  end

  test "handles test result output as array" do
    tests = [{ 'name' => 'test1', 'status' => 'fail', 'output' => ['some output'] }]
    tr = create(:submission_test_run, raw_results: { version: 2, status: 'fail', tests: tests })
    result = tr.test_results.first.to_h
    assert_equal 'some output', result[:output]
    assert_equal 'some output', result[:output_html]
  end

  test "truncate message" do
    message = 'a' * 66_000
    test_run = create(:submission_test_run, raw_results: { message: })

    assert test_run.message.bytesize < 65_536
  end

  test "truncated message is valid UTF-8 when the cut falls inside a character" do
    message = "#{'a' * 65_534}‘"
    test_run = create(:submission_test_run, raw_results: { message: })

    assert test_run.reload.message.valid_encoding?
    assert test_run.message.bytesize < 65_536
  end

  test "removes null bytes from message and output" do
    test_run = create(:submission_test_run, raw_results: { message: "foo\u0000bar", output: "baz\u0000qux" })

    assert_equal "foobar", test_run.reload.message
    assert_equal "bazqux", test_run.output
  end
end
