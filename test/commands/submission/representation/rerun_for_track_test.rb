require "test_helper"

# These tests run every job, with a fake in place of the track's representer.
class Submission::Representation::RerunForTrackTest < ActiveSupport::TestCase
  V1_SHA = "8b874172f74acad07ca880c71814a85eb883e2d7".freeze
  V2_SHA = "9f9d8f5bdac4411d0497af0f393ae76f2ab33a97".freeze

  setup do
    @track = create :track
    @exercise = create :practice_exercise, track: @track, slug: "space-age", git_sha: V1_SHA
    @new_asts = {}
    @tooling_jobs = []

    Submission.any_instance.expects(:representation_queued!).never
    Submission::TestRun::Init.expects(:call).never
    Submission::Analysis::Init.expects(:call).never
  end

  test "moves a whole group and its feedback, whichever submission is rerun first" do
    old = create_old_representation("old", :with_feedback, feedback_editor: create(:user), feedback_added_at: 1.year.ago)
    submissions = Array.new(3) { create_submission("old", new_ast: "new") }
    old.update!(source_submission: submissions.first)

    # A new submission made the new representation before the rerun
    newcomer = create_submission(nil, status: :queued)
    process!(newcomer, "new", reason: nil)
    refute newcomer.reload.exercise_representation.has_feedback?
    @new_asts[newcomer.id] = "new"

    rerun!

    new = representation("new")
    assert_equal old.feedback_markdown, new.feedback_markdown
    assert_equal old.feedback_html, new.feedback_html
    assert_equal old.feedback_type, new.feedback_type
    assert_equal old.feedback_author, new.feedback_author
    assert_equal old.feedback_editor, new.feedback_editor
    assert_equal old.reload.feedback_added_at, new.feedback_added_at
    assert_nil new.draft_feedback_markdown
    [*submissions, newcomer].each { |submission| assert_equal new, submission.reload.exercise_representation }
    assert_equal 4, new.num_submissions
  end

  test "moves a group without feedback" do
    create_old_representation("old")
    submissions = Array.new(2) { create_submission("old", new_ast: "new") }

    rerun!

    submissions.each { |submission| assert_equal representation("new"), submission.reload.exercise_representation }
    refute representation("new").has_feedback?
  end

  test "keeps feedback for each part of a group that splits" do
    old = create_old_representation("old", :with_feedback)
    submission_1 = create_submission("old", new_ast: "new 1")
    submission_2 = create_submission("old", new_ast: "new 2")

    rerun!

    [submission_1, submission_2].each do |submission|
      assert_equal 2, submission.reload.exercise_representation.representer_version
      assert_equal old.feedback_author, submission.exercise_representation.feedback_author
    end
  end

  test "keeps the first feedback when two groups merge, and doesn't loop" do
    create_old_representation("old 1", :with_feedback, feedback_markdown: "first")
    create_old_representation("old 2", :with_feedback, feedback_markdown: "second")
    submission_2 = create_submission("old 2", new_ast: "new")
    submission_1 = create_submission("old 1", new_ast: "new")

    rerun!

    # The newest submission is rerun first
    assert_equal "first", representation("new").feedback_markdown
    [submission_1, submission_2].each do |submission|
      assert_equal representation("new"), submission.reload.exercise_representation
    end
    assert_equal 2, @tooling_jobs.size
  end

  test "keeps feedback when the new representation has the same content" do
    old = create_old_representation("same", :with_feedback)
    submission = create_submission("same", new_ast: "same")

    rerun!

    refute_equal old, submission.reload.exercise_representation
    assert_equal old.feedback_author, submission.exercise_representation.feedback_author
    assert_equal 1, Submission::Representation.count
  end

  test "a solution on an older exercise version stays on that version" do
    use_exercise_version_2!
    old = create_old_representation("old v1", :with_feedback, feedback_markdown: "for v1", exercise_version: 1)
    create_old_representation("old v2", :with_feedback, feedback_markdown: "for v2", exercise_version: 2)
    on_version_1 = create_submission("old v1", new_ast: "new v1", git_sha: V1_SHA)
    on_version_2 = create_submission("old v2", new_ast: "new v2", git_sha: V2_SHA)

    rerun!

    assert_equal([1, "for v1"], on_version_1.reload.exercise_representation.then { |r| [r.exercise_version, r.feedback_markdown] })
    assert_equal([2, "for v2"], on_version_2.reload.exercise_representation.then { |r| [r.exercise_version, r.feedback_markdown] })
    assert_equal 1, on_version_1.submission_representation.exercise_representer_version
    assert_equal V1_SHA, on_version_1.git_sha
    assert_equal old.feedback_author, on_version_1.exercise_representation.feedback_author
    assert_equal 2, @tooling_jobs.size
  end

  test "keeps feedback given on the newer exercise version of an older solution" do
    use_exercise_version_2!
    # Giving an exercise a new version represents its older solutions against that version
    submission = create_submission("old", new_ast: "new", git_sha: V1_SHA)
    create_old_representation("old", exercise_version: 1, source_submission: submission)
    create_old_representation("old", :with_feedback, exercise_version: 2, source_submission: submission)
    assert submission.reload.exercise_representation.has_feedback?

    # The run for the older version finishes last
    rerun!(order: :reverse)

    refute representation("new", exercise_version: 1).has_feedback?
    assert representation("new", exercise_version: 2).has_feedback?
    assert_equal representation("new", exercise_version: 2), submission.reload.exercise_representation
    assert_equal 1, submission.submission_representation.exercise_representer_version
    assert_equal [V1_SHA, V2_SHA], @tooling_jobs.pluck(:git_sha).sort
  end

  test "a failed rerun changes nothing" do
    old = create_old_representation("old", :with_feedback)
    errored = create_submission("old", new_ast: :error)
    blank = create_submission("old", new_ast: "")
    before = [errored, blank].map { |submission| state(submission) }

    rerun!

    assert_equal(before, [errored, blank].map { |submission| state(submission) })
    assert_equal old, errored.reload.exercise_representation
    assert_equal [old], Exercise::Representation.all
  end

  %w[new error].each do |result|
    [true, false].each do |has_analyzer|
      test "never makes a submission pending (result: #{result}, analyzer: #{has_analyzer})" do
        @track.update!(has_analyzer:)
        statuses = Submission.representation_statuses.keys.product(Submission.analysis_statuses.keys, [nil, "old"])
        submissions = statuses.to_h do |representation_status, analysis_status, old_ast|
          submission = create_submission(old_ast, status: representation_status, new_ast: result == "new" ? "new" : :error)
          submission.update!(analysis_status:)
          submission.solution.update_iteration_status!
          [[representation_status, analysis_status, old_ast], submission]
        end
        pending_before = submissions.transform_values { |submission| pending?(submission) }

        rerun!

        submissions.each do |statuses, submission|
          pending = pending?(submission)
          refute pending, statuses.inspect unless pending_before[statuses]

          # Only an analysis can still hold up a submission that was stuck as queued.
          assert_equal has_analyzer && statuses.second == "queued", pending, statuses.inspect if statuses.first == "queued"
        end
      end
    end
  end

  test "shows a submission that has never been analysed as finished, with its group's feedback" do
    @track.update!(has_analyzer: true)
    create_old_representation("old", :with_feedback, feedback_type: :essential)
    create_submission("old", new_ast: "new")
    submission = create_submission(nil, status: :not_queued, new_ast: "new")
    submission.solution.update_iteration_status!
    assert_equal :no_automated_feedback, submission.solution.reload.iteration_status

    rerun!
    rerun!

    assert_equal representation("new"), submission.reload.exercise_representation
    assert_equal :essential_automated_feedback, submission.iteration.status.to_sym
  end

  test "keeps a draft as a draft" do
    create_old_representation("old", draft_feedback_markdown: "draft", draft_feedback_type: :essential)
    create_submission("old", new_ast: "new")

    rerun!

    assert_equal "draft", representation("new").draft_feedback_markdown
    assert_equal :essential, representation("new").draft_feedback_type
    refute representation("new").has_feedback?
  end

  test "keeps a draft as a draft when the submission had live feedback on an earlier representation" do
    create_old_representation("older", :with_feedback)
    create_old_representation("old", draft_feedback_markdown: "draft", draft_feedback_type: :essential)
    submission = create_submission("older", new_ast: "new")
    create(:submission_representation, submission:, ast: "old")

    rerun!

    assert_equal "draft", representation("new").draft_feedback_markdown
    refute representation("new").has_feedback?
  end

  %i[itself reverse].each do |order|
    test "live feedback wins over a draft when two groups merge (order: #{order})" do
      create_old_representation("old 1", :with_feedback, feedback_markdown: "live")
      create_old_representation("old 2", draft_feedback_markdown: "draft", draft_feedback_type: :essential)
      create_submission("old 1", new_ast: "new")
      create_submission("old 2", new_ast: "new")

      rerun!(order:)

      assert_equal "live", representation("new").feedback_markdown
    end
  end

  test "a draft never moves to another exercise version" do
    use_exercise_version_2!
    submission = create_submission("old", new_ast: "new", git_sha: V1_SHA)
    create_old_representation("old", draft_feedback_markdown: "draft", draft_feedback_type: :essential,
      exercise_version: 2, source_submission: submission)

    rerun!

    refute representation("new", exercise_version: 1).has_draft_feedback?
    assert representation("new", exercise_version: 2).has_draft_feedback?
  end

  test "represents a submission without a representation, as a normal run would" do
    @track.update!(has_analyzer: false)
    stuck = create_submission(nil, status: :queued, new_ast: "new")
    exceptioned = create_submission(nil, status: :exceptioned, new_ast: "new")
    create :submission_representation, submission: exceptioned, ast: nil, ops_status: 500
    errors_again = create_submission(nil, status: :queued, new_ast: :error)

    rerun!

    [stuck, exceptioned].each do |submission|
      assert submission.reload.representation_generated?
      assert_equal representation("new"), submission.exercise_representation
    end
    assert errors_again.reload.representation_exceptioned?
  end

  test "leaves a submission alone if it moves to a new exercise version while its rerun waits" do
    create_old_representation("old", :with_feedback)
    submission = create_submission("old", new_ast: "new")
    fake_representer!
    Submission::Representation::Rerun.(submission)
    use_exercise_version_2!
    submission.update!(git_sha: V2_SHA, exercise_representer_version: 2, representation_status: :queued)
    before = state(submission)

    process_tooling_jobs!

    assert_equal before, state(submission)
    assert representation("new").has_feedback?
  end

  test "moves a submission back to a representation it had before" do
    submission = create_submission("new", new_ast: "new")
    create(:submission_representation, submission:, ast: "old")
    create_old_representation("old")

    rerun!

    assert_equal representation("new"), submission.reload.exercise_representation
  end

  test "ignores submissions without an iteration and other tracks" do
    create :submission, solution: create(:practice_solution, exercise: @exercise)
    create(:iteration, submission: create(:submission, track: create(:track, :random_slug)))
    submission = create_submission("old", new_ast: "new")

    rerun!

    assert_equal [submission], @tooling_jobs.pluck(:submission)
  end

  test "skips a submission that always raises, and finishes the exercise" do
    submissions = Array.new(60) { create_submission("old", new_ast: "new") }
    broken = submissions[-10]
    fake_representer!
    original = Submission::Representation::Init.method(:call)
    Submission::Representation::Init.stubs(:call).with do |submission, **kwargs|
      raise Git::MissingCommitError, submission.git_sha if submission == broken

      original.unbind.bind_call(Submission::Representation::Init, submission, **kwargs)
      true
    end
    Sentry.expects(:capture_exception).with(instance_of(Git::MissingCommitError), extra: { submission_id: broken.id }).once

    rerun!

    assert_equal (submissions - [broken]).map(&:id).sort, @tooling_jobs.map { |job| job[:submission].id }.sort
    (submissions - [broken]).each { |submission| assert_equal representation("new"), submission.reload.exercise_representation }
    assert performed_commands["Submission::Representation::FinishRerun"].positive?
  end

  test "starting the rerun again stops the chain that's already running" do
    submissions = Array.new(60) { create_submission(nil, status: :queued, new_ast: "new") }
    fake_representer!
    run_first_chunk!
    assert_equal 50, @tooling_jobs.size
    first_chain = enqueued_jobs.dup
    clear_enqueued_jobs

    Submission::Representation::RerunForTrack.(@track)
    perform_enqueued_jobs_until_empty
    enqueued_jobs.concat(first_chain)
    perform_enqueued_jobs_until_empty

    assert_equal 50 + 60, @tooling_jobs.size
    assert_equal submissions.map(&:id).sort, @tooling_jobs.drop(50).map { |job| job[:submission].id }.sort
    assert_equal 1, performed_commands["Submission::Representation::FinishRerun"]
  end

  test "a chain that was lost can be started again" do
    submissions = Array.new(60) { create_submission(nil, status: :queued, new_ast: "new") }
    fake_representer!
    run_first_chunk!

    # The worker running the next chunk was killed, and the job was lost
    clear_enqueued_jobs
    @tooling_jobs.clear
    Submission::Representation::RerunForTrack.(@track)
    perform_enqueued_jobs_until_empty

    assert_equal submissions.map(&:id).sort, @tooling_jobs.map { |job| job[:submission].id }.sort
  end

  test "moves published solutions in batches" do
    old = create_old_representation("old")
    template = create_submission("old", new_ast: "new", published_as: old)
    rerun!
    new = representation("new")
    clone_published_solutions!(template, 2_499)
    Exercise::Representation::Recache.(old)
    clear_enqueued_jobs

    updates = []
    count_updates = ->(*, payload) { updates << payload[:sql] if payload[:sql].start_with?("UPDATE solutions") }
    ActiveSupport::Notifications.subscribed(count_updates, "sql.active_record") do
      Submission::Representation::FinishRerun.(@exercise)
    end

    assert_equal 3, updates.size
    assert_equal 2_500, Solution.where(published_exercise_representation_id: new.id).count
    assert_equal 2_500, new.reload.num_published_solutions
    assert_equal 0, old.reload.num_published_solutions
  end

  test "reruns the whole chunk again when a submission raises" do
    create_old_representation("old", :with_feedback)
    submissions = Array.new(3) { create_submission("old", new_ast: "new") }
    fake_representer!
    original = Submission::Representation::Rerun.method(:call)
    failures = [ActiveRecord::LockWaitTimeout]
    Submission::Representation::Rerun.stubs(:call).with do |submission|
      raise failures.pop, "lock" if failures.any? && submission == submissions.second

      original.unbind.bind_call(Submission::Representation::Rerun, submission)
      true
    end
    Sentry.expects(:capture_exception).once
    clear_enqueued_jobs

    assert_raises(ActiveRecord::LockWaitTimeout) { Submission::Representation::RerunBatch.(@exercise, "chain") }
    assert_no_enqueued_jobs

    # The job system retries the job
    Submission::Representation::RerunBatch.(@exercise, "chain")
    perform_enqueued_jobs_until_empty
    process_tooling_jobs!
    perform_enqueued_jobs_until_empty

    submissions.each { |submission| assert_equal representation("new"), submission.reload.exercise_representation }
    assert representation("new").has_feedback?
    assert_equal 3, Submission::Representation.where(ast_digest: Submission::Representation.digest_ast("new")).count
  end

  test "moves the published solutions once the results are in" do
    old = create_old_representation("old")
    submissions = Array.new(5) { create_submission("old", new_ast: "new", published_as: old) }
    Exercise::Representation::Recache.(old)
    assert_equal 5, old.reload.num_published_solutions

    rerun!

    submissions.each { |submission| assert_equal representation("new"), submission.solution.reload.published_exercise_representation }
    assert_equal 0, old.reload.num_published_solutions
    assert_equal 5, representation("new").num_published_solutions
    assert_equal 5, representation("new").num_submissions
  end

  test "leaves published solutions and cached columns alone until the exercise finishes" do
    old = create_old_representation("old")
    submissions = Array.new(3) { create_submission("old", new_ast: "new", published_as: old) }
    Exercise::Representation::Recache.(old)
    clear_enqueued_jobs
    fake_representer!
    Submission::Representation::RerunForTrack.(@track)
    perform_enqueued_jobs_until_empty
    clear_enqueued_jobs

    process_tooling_jobs!

    submissions.each { |submission| assert_equal old, submission.solution.reload.published_exercise_representation }
    assert_equal 3, old.reload.num_published_solutions
    assert_equal 0, representation("new").num_published_solutions
    assert_enqueued_jobs 1, only: ->(job) { command_name(job) == "Submission::Representation::FinishRerun" }
  end

  test "the cached columns are the same as a full recache gives" do
    old = create_old_representation("old")
    other = create_old_representation("other")
    submissions = Array.new(4) { create_submission("old", new_ast: "new", published_as: old) }
    staying = create_submission("other", new_ast: "other", published_as: other)
    splitting = create_submission("other", new_ast: "new", published_as: other)
    create_submission("old", new_ast: "new").solution.update!(published_at: nil, published_exercise_representation: old)
    submissions.first.solution.update_column(:user_id, create(:user, :ghost).id)
    create :user_track, user: submissions.second.solution.user, track: @track, reputation: 5
    create :user_track, user: submissions.third.solution.user, track: @track, reputation: 20
    create :user_track, user: splitting.solution.user, track: @track, reputation: 3
    submissions.third.solution.update_column(:num_loc, 7)
    staying.solution.update_column(:num_loc, 4)
    create(:submission, solution: staying.solution).tap { |submission| submission.update!(tests_status: :failed) }

    rerun!
    cached = cached_columns

    Exercise::Representation.find_each do |representation|
      Exercise::Representation::Recache.(representation, force: true)
      Exercise::Representation::UpdateNumSubmissions.(representation)
    end
    assert_equal cached_columns, cached
    assert_equal submissions.third.solution, representation("new").prestigious_solution
    assert_equal submissions.second.solution, representation("new").oldest_solution
    assert_equal 5, representation("new").num_published_solutions
  end

  test "the finish job's queries don't grow with the exercise" do
    old = create_old_representation("old")
    create_submission("old", new_ast: "new", published_as: old)
    rerun!
    queries_for_one = finish_queries

    Array.new(6) { create_submission("old", new_ast: "new", published_as: old) }
    rerun!

    assert_equal queries_for_one, finish_queries
    assert_equal 7, representation("new").num_published_solutions
  end

  test "reads every submission once across chunks" do
    submissions = Array.new(120) { create_submission(nil, status: :queued, new_ast: "new") }

    rerun!

    assert_equal submissions.map(&:id).sort, @tooling_jobs.map { |job| job[:submission].id }.sort
    assert_equal 4, performed_commands["Submission::Representation::RerunBatch"]
  end

  test "finishes each exercise once" do
    Submission::File.any_instance.stubs(:content).returns("some code")
    @track.update!(has_representer: false, has_analyzer: false)
    other_exercise = create :practice_exercise, track: @track, slug: "bob"
    [@exercise, @exercise, other_exercise, other_exercise].each do |exercise|
      submission = create_submission("old", exercise:)
      create :submission_file, submission:, filename: "#{exercise.slug.underscore}.rb", content: nil
    end

    rerun!

    finishes = queue_adapter.performed_jobs.select { |job| job["arguments"].first == "Submission::Representation::FinishRerun" }
    assert_equal 2, finishes.size
    assert_equal [@exercise, other_exercise].map(&:to_global_id).map(&:to_s).sort,
      finishes.map { |job| job["arguments"].second["_aj_globalid"] }.sort
  end

  test "a restart half way through the finish gives the same result" do
    old = create_old_representation("old")
    submissions = Array.new(3) { create_submission("old", new_ast: "new", published_as: old) }
    clear_enqueued_jobs
    fake_representer!
    Submission::Representation::RerunForTrack.(@track)
    perform_enqueued_jobs_until_empty
    process_tooling_jobs!
    clear_enqueued_jobs

    finish = Submission::Representation::FinishRerun.new(@exercise)
    finish.singleton_class.prepend(Module.new do
      def move_published_solutions!
        super
        raise "restarted"
      end
    end)
    Sentry.expects(:capture_exception).once
    assert_raises(RuntimeError) { finish.() }
    submissions.each { |submission| assert_equal representation("new"), submission.solution.reload.published_exercise_representation }
    assert_equal 3, old.reload.num_published_solutions

    Submission::Representation::FinishRerun.(@exercise)

    assert_equal 0, old.reload.num_published_solutions
    assert_equal 3, representation("new").num_published_solutions
  end

  test "uses what students stored in the meantime" do
    old = create_old_representation("old")
    resubmitted = create_submission("old", new_ast: "new", published_as: old)
    clear_enqueued_jobs
    fake_representer!
    Submission::Representation::RerunForTrack.(@track)
    perform_enqueued_jobs_until_empty
    process_tooling_jobs!
    clear_enqueued_jobs

    # A student submits a new iteration, and it's represented normally, before the exercise finishes
    newer = create(:submission, solution: resubmitted.solution, git_sha: @exercise.git_sha, tests_status: :passed)
    create(:iteration, submission: newer, solution: resubmitted.solution)
    process!(newer, "newer", reason: nil)

    Submission::Representation::FinishRerun.(@exercise)
    cached = cached_columns
    assert_equal representation("newer"), resubmitted.solution.reload.published_exercise_representation

    # The normal run's own jobs change nothing more
    2.times { perform_enqueued_jobs(only: ->(job) { command_name(job).match?(/Representation|Recache|NumSubmissions/) }) }
    assert_equal representation("newer"), resubmitted.solution.reload.published_exercise_representation
    assert_equal cached, cached_columns
    assert_equal 1, representation("newer").num_published_solutions
  end

  test "updates the solution's iteration status when it gets feedback" do
    create_old_representation("old 1", :with_feedback, feedback_type: :essential)
    create_old_representation("old 2")
    submission = create_submission("old 2", new_ast: "new")
    create_submission("old 1", new_ast: "new")
    submission.update!(tests_status: :passed, analysis_status: :completed)
    assert_equal :no_automated_feedback, submission.solution.reload.iteration_status

    rerun!

    assert_equal :essential_automated_feedback, submission.solution.reload.iteration_status
  end

  test "keeps the mentor of the submission" do
    mentor = create :user
    submission = create_submission("old", new_ast: "new")
    submission.submission_representation.update!(mentored_by: mentor)

    rerun!

    assert_equal mentor, submission.reload.submission_representation.mentored_by
    assert_equal "new", submission.exercise_representation.ast
  end

  test "uses a bounded number of jobs, and notifies nobody" do
    create_old_representation("old", :with_feedback, feedback_type: :essential)
    60.times { create_submission("old", new_ast: "new") }

    assert_no_difference -> { User::Notification.count } do
      rerun!
    end

    assert_equal 60, @tooling_jobs.size
    # The first finish comes at the end of the chain, and the second once the results are in
    assert_equal({
      "Submission::Representation::RerunBatch" => 3,
      "Submission::Representation::FinishRerun" => 2
    }, performed_commands)
    assert_equal [:background], performed_queues
  end

  test "changes nothing the second time" do
    create_old_representation("old 1", :with_feedback)
    create_old_representation("old 2", :with_feedback)
    create_submission("old 1", new_ast: "new")
    create_submission("old 2", new_ast: "new")
    create_submission("old 2", new_ast: "new 2")
    create_submission("old 2", new_ast: :error)
    create_submission(nil, status: :queued, new_ast: "new")
    create_submission(nil, status: :queued, new_ast: :error)
    rerun!
    before = everything

    queue_adapter.performed_jobs.clear
    @tooling_jobs.clear
    rerun!

    assert_equal before, everything
    assert_equal 6, @tooling_jobs.size
    assert_equal %w[Submission::Representation::FinishRerun Submission::Representation::RerunBatch], performed_commands.keys.sort
    assert_equal 1, performed_commands["Submission::Representation::FinishRerun"]
  end

  test "works on a track without its own representer" do
    Submission::File.any_instance.stubs(:content).returns("some code")
    @track.update!(has_representer: false, has_analyzer: false)
    old = create_old_representation("old", :with_feedback)
    submission = create_submission("old")
    stuck = create_submission(nil, status: :queued)
    empty = create_submission("old")
    [submission, stuck].each { |sub| create :submission_file, submission: sub, filename: "space_age.rb", content: nil }

    rerun!

    new = submission.reload.exercise_representation
    assert_equal 0, new.representer_version
    assert_equal old.feedback_author, new.feedback_author
    assert_equal new, stuck.reload.exercise_representation
    assert stuck.representation_generated?
    assert_equal old, empty.reload.exercise_representation
    assert_empty @tooling_jobs
  end

  private
  def use_exercise_version_2!
    @exercise.update_columns(git_sha: V2_SHA, representer_version: 2)
  end

  def create_old_representation(ast, *traits, source_submission: create_source_submission, **attributes)
    create(:exercise_representation, *traits, exercise: @exercise, ast:, source_submission:, **attributes)
  end

  def create_source_submission = create(:submission, solution: create(:practice_solution, exercise: @exercise))

  def create_submission(old_ast, new_ast: nil, status: :generated, git_sha: @exercise.git_sha, published_as: nil, exercise: @exercise)
    version = git_sha == V2_SHA ? 2 : 1
    solution = create(:practice_solution, (published_as ? :published : :completed), exercise:,
      published_exercise_representation: published_as)
    submission = create(:submission, solution:, git_sha:, tests_status: :passed, representation_status: status,
      exercise_representer_version: version)
    create(:submission_representation, submission:, ast: old_ast, exercise_representer_version: version) if old_ast
    create(:iteration, submission:)
    @new_asts[submission.id] = new_ast
    submission
  end

  def fake_representer!
    return if @representer_faked

    @representer_faked = true
    ToolingJob::Create.stubs(:call).with do |submission, type, git_sha:, run_in_background:, context:|
      raise "broken" if @new_asts[submission.id] == :raise

      assert_equal :representer, type
      assert run_in_background
      @tooling_jobs << { submission:, git_sha:, reason: context[:reason] }
    end
  end

  def rerun!(order: :itself)
    fake_representer! if @track.has_representer?
    clear_enqueued_jobs
    queue_adapter.performed_jobs.clear

    statuses = Submission.order(:id).pluck(:representation_status)
    Submission::Representation::RerunForTrack.(@track)
    perform_enqueued_jobs_until_empty
    assert_equal statuses, Submission.order(:id).pluck(:representation_status) if @track.has_representer?

    process_tooling_jobs!(order)
    perform_enqueued_jobs_until_empty
  end

  def process_tooling_jobs!(order = :itself)
    @tooling_jobs.public_send(order).each do |job|
      process!(job[:submission], @new_asts[job[:submission].id], **job.except(:submission))
    end
  end

  def process!(submission, ast, reason:, git_sha: submission.git_sha)
    status = ast == :error ? 500 : 200
    ast = nil if ast == :error

    Submission::Representation::Process.(
      create_representer_job!(submission, execution_status: status, ast:, mapping: {}, metadata: { version: 2 }, reason:, git_sha:)
    )
  end

  def pending?(submission)
    submission = Submission.find(submission.id)
    assert_equal submission.iteration.status.to_sym, submission.solution.iteration_status
    submission.iteration.status.analyzing?
  end

  def representation(ast, **attributes)
    Exercise::Representation.find_by!(ast:, representer_version: 2, **attributes)
  end

  def state(submission)
    submission.reload
    [submission.attributes, submission.submission_representation, submission.representer_feedback, submission.solution.attributes]
  end

  def everything
    [Exercise::Representation, Submission::Representation, Submission, Solution, Iteration].map do |model|
      model.order(:id).map(&:attributes)
    end
  end

  CACHED_COLUMNS = %w[id num_published_solutions oldest_solution_id prestigious_solution_id prestigious_solution_num_loc
                      prestigious_solution_author_track_reputation num_submissions last_submitted_at].freeze
  private_constant :CACHED_COLUMNS

  def cached_columns = Exercise::Representation.order(:id).map { |representation| representation.attributes.slice(*CACHED_COLUMNS) }

  # The queries that FinishRerun runs, with any numbers and lists of numbers taken out
  def finish_queries
    exercise = Exercise.find(@exercise.id)
    queries = []
    instantiated = 0
    count_queries = ->(*, payload) { queries << payload[:sql].gsub(/\d+(,\s*\d+)*/, "N") unless payload[:name] == "SCHEMA" }
    count_records = ->(*, payload) { instantiated += payload[:record_count] }

    ActiveSupport::Notifications.subscribed(count_queries, "sql.active_record") do
      ActiveSupport::Notifications.subscribed(count_records, "instantiation.active_record") do
        Submission::Representation::FinishRerun.(exercise)
      end
    end

    assert_equal 0, instantiated
    queries
  end

  def run_first_chunk!
    clear_enqueued_jobs
    Submission::Representation::RerunForTrack.(@track)
    clear_enqueued_jobs
    Submission::Representation::RerunBatch.(@exercise, Rails.cache.read(Submission::Representation::RerunBatch.chain_key(@exercise)))
  end

  # Copies a published solution, with its submission, iteration and links, as
  # fast as the database can.
  def clone_published_solutions!(template, num)
    # Every copy's id is above the ids already in each table
    offset = [Solution, Submission, Iteration, Submission::Representation].map { |model| model.maximum(:id).to_i }.max
    solution = template.solution
    clone_rows!("solutions", solution.id, num, "'id', #{offset} + g, 'uuid', md5('s' || g), " \
      "'public_uuid', md5('p' || g), 'unique_key', md5('k' || g), 'user_id', #{solution.user_id}")
    clone_rows!("submissions", template.id, num, "'id', #{offset} + g, 'uuid', md5('b' || g), 'solution_id', #{offset} + g")
    clone_rows!("iterations", template.iteration.id, num,
      "'id', #{offset} + g, 'uuid', md5('i' || g), 'solution_id', #{offset} + g, 'submission_id', #{offset} + g")
    Submission::Representation.where(submission: template).each_with_index do |link, idx|
      clone_rows!("submission_representations", link.id, num,
        "'id', #{offset + (idx * num)} + g, 'submission_id', #{offset} + g, 'tooling_job_id', md5('#{idx}' || g)")
    end
  end

  def clone_rows!(table, id, num, changes)
    ActiveRecord::Base.connection.execute(<<~SQL)
      INSERT INTO #{table}
      SELECT (jsonb_populate_record(NULL::#{table}, to_jsonb(t) || jsonb_build_object(#{changes}))).*
      FROM #{table} t, generate_series(1, #{num}) g
      WHERE t.id = #{id}
    SQL
  end

  def command_name(job) = (job["arguments"] || job[:args]).first.to_s
  def performed_commands = queue_adapter.performed_jobs.map { |job| job["arguments"].first }.tally
  def performed_queues = queue_adapter.performed_jobs.map { |job| job["queue_name"].to_sym }.uniq
end
