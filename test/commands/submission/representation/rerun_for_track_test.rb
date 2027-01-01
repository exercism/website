require "test_helper"

# These tests run every job. Only the request to Rosetta is faked. Each
# submission's file is named after the representation Rosetta should return.
class Submission::Representation::RerunForTrackTest < ActiveSupport::TestCase
  V1_SHA = "8b874172f74acad07ca880c71814a85eb883e2d7".freeze
  V2_SHA = "9f9d8f5bdac4411d0497af0f393ae76f2ab33a97".freeze

  setup do
    Submission::File.any_instance.stubs(:content).returns("some code")
    @track = create :track, slug: "zig", has_representer: false, has_analyzer: false
    @exercise = create :practice_exercise, track: @track, slug: "space-age", git_sha: V1_SHA
    @rosetta_calls = []
    stub_request(:post, Exercism.config.rosetta_url).to_return { |request| fake_rosetta(JSON.parse(request.body)) }

    Submission.any_instance.expects(:representation_queued!).never
    Submission::TestRun::Init.expects(:call).never
    Submission::Analysis::Init.expects(:call).never
  end

  test "moves a whole group and its feedback, whichever submission is rerun first" do
    old = create_old_representation("old", :with_feedback, feedback_editor: create(:user), feedback_added_at: 1.year.ago)
    submissions = Array.new(3) { create_submission("old", new_ast: "new") }
    old.update!(source_submission: submissions.first)

    # A new submission made the new representation before the rerun
    newcomer = create_submission(nil, status: :queued, new_ast: "new")
    process!(newcomer, "new")
    refute newcomer.reload.exercise_representation.has_feedback?

    rerun!

    new = representation("new")
    assert_equal old.feedback_markdown, new.feedback_markdown
    assert_equal old.feedback_type, new.feedback_type
    assert_equal old.feedback_author, new.feedback_author
    assert_equal old.feedback_editor, new.feedback_editor
    assert_equal old.reload.feedback_added_at, new.feedback_added_at
    assert_nil new.draft_feedback_markdown
    [*submissions, newcomer].each { |submission| assert_equal new, submission.reload.exercise_representation }
    assert_equal 4, new.num_submissions
  end

  test "keeps feedback for each part of a group that splits" do
    old = create_old_representation("old", :with_feedback)
    submission_1 = create_submission("old", new_ast: "new-1")
    submission_2 = create_submission("old", new_ast: "new-2")

    rerun!

    [submission_1, submission_2].each do |submission|
      assert_equal 2, submission.reload.exercise_representation.representer_version
      assert_equal old.feedback_author, submission.exercise_representation.feedback_author
    end
  end

  test "keeps the first feedback when two groups merge" do
    create_old_representation("old 1", :with_feedback, feedback_markdown: "first")
    create_old_representation("old 2", :with_feedback, feedback_markdown: "second")
    create_submission("old 2", new_ast: "new")
    create_submission("old 1", new_ast: "new")

    rerun!

    # The newest submission is rerun first
    assert_equal "first", representation("new").feedback_markdown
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
    @exercise.update_columns(git_sha: V2_SHA, representer_version: 2)
    create_old_representation("old v1", :with_feedback, feedback_markdown: "for v1", exercise_version: 1)
    create_old_representation("old v2", :with_feedback, feedback_markdown: "for v2", exercise_version: 2)
    on_version_1 = create_submission("old v1", new_ast: "new-v1", git_sha: V1_SHA)
    on_version_2 = create_submission("old v2", new_ast: "new-v2", git_sha: V2_SHA)

    rerun!

    assert_equal([1, "for v1"], on_version_1.reload.exercise_representation.then { |r| [r.exercise_version, r.feedback_markdown] })
    assert_equal([2, "for v2"], on_version_2.reload.exercise_representation.then { |r| [r.exercise_version, r.feedback_markdown] })
  end

  test "a failed rerun changes nothing" do
    old = create_old_representation("old", :with_feedback)
    submissions = %i[rejected unrepresentable].map { |result| create_submission("old", new_ast: result) }
    before = submissions.map { |submission| state(submission) }

    rerun!

    assert_equal(before, submissions.map { |submission| state(submission) })
    assert_equal [old], Exercise::Representation.all
  end

  %w[new rejected].each do |result|
    [true, false].each do |has_analyzer|
      test "never makes a submission pending (result: #{result}, analyzer: #{has_analyzer})" do
        @track.update!(has_analyzer:)
        statuses = Submission.representation_statuses.keys.product(Submission.analysis_statuses.keys, [nil, "old"])
        submissions = statuses.to_h do |representation_status, analysis_status, old_ast|
          submission = create_submission(old_ast, status: representation_status, new_ast: result == "new" ? "new" : :rejected)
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

  [true, false].each do |live_first|
    test "live feedback wins over a draft when two groups merge (live rerun first: #{live_first})" do
      create_old_representation("live", :with_feedback, feedback_markdown: "live")
      create_old_representation("draft", draft_feedback_markdown: "draft", draft_feedback_type: :essential)
      olds = live_first ? %w[draft live] : %w[live draft]
      olds.each { |old| create_submission(old, new_ast: "new") }

      rerun!

      assert_equal "live", representation("new").feedback_markdown
    end
  end

  test "represents a submission without a representation, as a normal run would" do
    stuck = create_submission(nil, status: :queued, new_ast: "new")
    exceptioned = create_submission(nil, status: :exceptioned, new_ast: "new")
    create :submission_representation, submission: exceptioned, ast: nil, ops_status: 500
    rejected = create_submission(nil, status: :queued, new_ast: :rejected)
    unrepresentable = create_submission(nil, status: :queued, new_ast: :unrepresentable)

    rerun!

    [stuck, exceptioned].each do |submission|
      assert submission.reload.representation_generated?
      assert_equal representation("new"), submission.exercise_representation
    end
    assert rejected.reload.representation_exceptioned?
    assert unrepresentable.reload.representation_unrepresentable?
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

    assert_equal [submission.id], @rosetta_calls
  end

  test "reads every submission once across batches" do
    submissions = Array.new(120) { create_submission(nil, status: :queued, new_ast: "new") }

    rerun!

    assert_equal submissions.map(&:id).sort, @rosetta_calls.sort
    assert_equal 4, performed_commands["Submission::Representation::RerunBatch"]
  end

  test "skips a submission that raises, and finishes the exercise" do
    old = create_old_representation("old")
    submissions = Array.new(60) { create_submission("old", new_ast: "new", published_as: old) }
    broken = submissions[-10]
    broken.files.first.update!(filename: "raise.#{broken.id}.txt")
    Sentry.expects(:capture_exception).with(instance_of(JSON::ParserError), extra: { submission_id: broken.id }).once

    rerun!

    (submissions - [broken]).each do |submission|
      assert_equal representation("new"), submission.solution.reload.published_exercise_representation
    end
    assert_equal 59, representation("new").num_published_solutions
  end

  test "retries the whole batch when Rosetta can't be reached" do
    submissions = Array.new(3) { create_submission("old", new_ast: "new") }
    stub_request(:post, Exercism.config.rosetta_url).to_raise(Errno::ECONNREFUSED).then.
      to_return { |request| fake_rosetta(JSON.parse(request.body)) }
    Sentry.expects(:capture_exception).never
    clear_enqueued_jobs

    assert_raises(Submission::Representation::Generate::RosettaTemporarilyUnavailable) do
      Submission::Representation::RerunBatch.(@exercise)
    end
    assert_no_enqueued_jobs

    # The job system retries the job
    Submission::Representation::RerunBatch.(@exercise)
    perform_enqueued_jobs_until_empty

    submissions.each { |submission| assert_equal representation("new"), submission.reload.exercise_representation }
  end

  test "moves published solutions and recaches their representations" do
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
    Exercise::Representation::Recache.(old)

    rerun!

    new = representation("new")
    [*submissions, splitting].each { |submission| assert_equal new, submission.solution.reload.published_exercise_representation }
    assert_equal 5, new.num_published_solutions
    assert_equal 6, new.num_submissions
    assert_equal submissions.third.solution, new.prestigious_solution
    assert_equal 20, new.prestigious_solution_author_track_reputation
    assert_equal 7, new.prestigious_solution_num_loc
    assert_equal submissions.second.solution, new.oldest_solution
    assert_equal 1, representation("other").num_published_solutions
    assert_equal staying.solution, representation("other").prestigious_solution
    assert_equal 0, old.reload.num_published_solutions
  end

  test "fills the new groups before it empties the old ones" do
    olds = Array.new(3) { |idx| create_old_representation("old-#{idx}") }
    olds.each_with_index { |old, idx| create_submission(old.ast, new_ast: "new-#{idx}", published_as: old) }
    olds.each { |old| Exercise::Representation::Recache.(old) }
    clear_enqueued_jobs
    Submission::Representation::RerunForTrack.(@track)
    moving = ->(job) { command_name(job).match?(/RerunBatch|FinishRerun/) }
    perform_enqueued_jobs(only: moving) while enqueued_jobs.any?(&moving)
    clear_enqueued_jobs

    # One representation for each job
    with_recache_batch_size(1) do
      before_id = nil
      6.times do
        Submission::Representation::RecacheAfterRerun.(@exercise, before_id:)
        before_id = enqueued_jobs.last[:args].last["before_id"]
        clear_enqueued_jobs

        assert_operator Exercise::Representation.where(exercise: @exercise).sum(:num_published_solutions), :>=, 3
      end
    end
    assert_equal 3, Exercise::Representation.where(exercise: @exercise).sum(:num_published_solutions)
  end

  test "moves published solutions in batches" do
    old = create_old_representation("old")
    template = create_submission("old", new_ast: "new", published_as: old)
    rerun!
    new = representation("new")
    clone_published_solutions!(template, 2_499)
    Exercise::Representation::Recache.(old)
    clear_enqueued_jobs
    queue_adapter.performed_jobs.clear

    Submission::Representation::FinishRerun.(@exercise)
    perform_enqueued_jobs_until_empty

    # The first job and 4 more move 500 each, and the last finds none left
    assert_equal 5, performed_commands["Submission::Representation::FinishRerun"]
    assert_equal 2_500, Solution.where(published_exercise_representation_id: new.id).count
    assert_equal 2_500, new.reload.num_published_solutions
    assert_equal 0, old.reload.num_published_solutions
  end

  test "running the rerun again after a job is lost finishes it" do
    old = create_old_representation("old")
    submissions = Array.new(3) { create_submission("old", new_ast: "new", published_as: old) }
    Exercise::Representation::Recache.(old)
    clear_enqueued_jobs

    # The solutions move, then the job that recaches the representations is lost
    Submission::Representation::RerunForTrack.(@track)
    moving = ->(job) { command_name(job).match?(/RerunBatch|FinishRerun/) }
    perform_enqueued_jobs(only: moving) while enqueued_jobs.any?(&moving)
    clear_enqueued_jobs
    submissions.each { |submission| assert_equal representation("new"), submission.solution.reload.published_exercise_representation }
    assert_equal 3, old.reload.num_published_solutions

    rerun!

    assert_equal 0, old.reload.num_published_solutions
    assert_equal 3, representation("new").num_published_solutions
  end

  test "uses what students stored in the meantime" do
    old = create_old_representation("old")
    resubmitted = create_submission("old", new_ast: "new", published_as: old)
    clear_enqueued_jobs
    Submission::Representation::RerunBatch.(@exercise)
    clear_enqueued_jobs

    # A student submits a new iteration, and it's represented normally, before the exercise finishes
    newer = create(:submission, solution: resubmitted.solution, git_sha: @exercise.git_sha, tests_status: :passed)
    create(:iteration, submission: newer, solution: resubmitted.solution)
    process!(newer, "newer")
    clear_enqueued_jobs

    Submission::Representation::FinishRerun.(@exercise)
    perform_enqueued_jobs_until_empty

    assert_equal representation("newer"), resubmitted.solution.reload.published_exercise_representation
    assert_equal 1, representation("newer").num_published_solutions
    assert_equal 0, old.reload.num_published_solutions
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

  test "notifies nobody, and uses the background queue" do
    create_old_representation("old", :with_feedback, feedback_type: :essential)
    3.times { create_submission("old", new_ast: "new") }

    assert_no_difference -> { User::Notification.count } do
      rerun!
    end

    assert_equal [:background], performed_queues
  end

  test "changes nothing the second time" do
    old = create_old_representation("old 1", :with_feedback)
    create_old_representation("old 2", :with_feedback)
    create_submission("old 1", new_ast: "new", published_as: old)
    create_submission("old 2", new_ast: "new")
    create_submission("old 2", new_ast: "new-2")
    create_submission("old 2", new_ast: :rejected)
    create_submission(nil, status: :queued, new_ast: "new")
    create_submission(nil, status: :queued, new_ast: :unrepresentable)
    rerun!
    before = everything

    @rosetta_calls.clear
    rerun!

    assert_equal before, everything
    assert_equal 6, @rosetta_calls.size
  end

  private
  def create_old_representation(ast, *traits, source_submission: create_source_submission, **attributes)
    create(:exercise_representation, *traits, exercise: @exercise, ast:, source_submission:, **attributes)
  end

  def create_source_submission = create(:submission, solution: create(:practice_solution, exercise: @exercise))

  def create_submission(old_ast, new_ast: nil, status: :generated, git_sha: @exercise.git_sha, published_as: nil)
    version = git_sha == V2_SHA ? 2 : 1
    solution = create(:practice_solution, (published_as ? :published : :completed), exercise: @exercise,
      published_exercise_representation: published_as)
    submission = create(:submission, solution:, git_sha:, tests_status: :passed, representation_status: status,
      exercise_representer_version: version)
    create(:submission_file, submission:, filename: "#{new_ast}.#{submission.id}.txt", content: nil) if new_ast
    create(:submission_representation, submission:, ast: old_ast, exercise_representer_version: version) if old_ast
    create(:iteration, submission:)
    submission
  end

  def fake_rosetta(request)
    ast, submission_id = request["solution_files"].keys.first.split(".")
    @rosetta_calls << submission_id.to_i
    error = { representation: { version: 2, error: { type: "parse_error" } } }

    case ast
    when "rejected" then { status: 400 }
    when "unrepresentable" then { status: 200, body: error.to_json }
    when "raise" then { status: 200, body: "not json" }
    else { status: 200, body: { representation: { representation: ast, mapping: {}, version: 2 } }.to_json }
    end
  end

  def rerun!
    clear_enqueued_jobs
    queue_adapter.performed_jobs.clear

    Submission::Representation::RerunForTrack.(@track)
    perform_enqueued_jobs_until_empty
  end

  def process!(submission, ast)
    Submission::Representation::ProcessResults.(
      Submission.find(submission.id), submission.git_sha, nil,
      SecureRandom.uuid, 200, ast, Submission::Representation.digest_ast(ast), {}, 2, 1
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

  def with_recache_batch_size(size)
    klass = Submission::Representation::RecacheAfterRerun
    original = klass.const_get(:BATCH_SIZE)
    klass.send(:remove_const, :BATCH_SIZE)
    klass.const_set(:BATCH_SIZE, size)
    yield
  ensure
    klass.send(:remove_const, :BATCH_SIZE)
    klass.const_set(:BATCH_SIZE, original)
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

class Submission::Representation::RerunForTrackOnOtherTracksTest < ActiveSupport::TestCase
  test "refuses a track that doesn't get its representations from Rosetta" do
    track = create :track, :random_slug

    assert_raises(RuntimeError) { Submission::Representation::RerunForTrack.(track) }
  end
end
