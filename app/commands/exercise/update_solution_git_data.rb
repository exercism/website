class Exercise
  class UpdateSolutionGitData
    include Mandate

    initialize_with :exercise, :old_git_important_files_hash

    def call
      # We use loop here and for the things below to avoid locking millions of records
      # We just keep going until we run out of records to update.
      loop do
        ids = Solution.where(exercise:, git_important_files_hash: old_git_important_files_hash).
          limit(BATCH_UPDATE_SIZE).pluck(:id)

        Solution.where(id: ids).update_all(
          git_sha: new_git_sha,
          git_slug: new_git_slug,
          git_important_files_hash: new_git_important_files_hash,
          updated_at: Time.current
        )
        break if ids.length < BATCH_UPDATE_SIZE
      end

      loop do
        ids = Submission.where(exercise:, git_important_files_hash: old_git_important_files_hash).
          limit(BATCH_UPDATE_SIZE).pluck(:id)

        Submission.where(id: ids).update_all(
          git_sha: new_git_sha,
          git_slug: new_git_slug,
          git_important_files_hash: new_git_important_files_hash,
          updated_at: Time.current
        )
        break if ids.length < BATCH_UPDATE_SIZE
      end

      loop do
        # The exercise check is a scalar subquery on purpose. With a join, Postgres can cache a
        # hash-join plan that reads every submission of the exercise on every batch (67s for an
        # exercise with 126k submissions). The subquery forces a primary-key lookup per test run.
        ids = Submission::TestRun.
          where(git_important_files_hash: old_git_important_files_hash).
          where("(SELECT s.exercise_id FROM submissions s WHERE s.id = submission_test_runs.submission_id) = ?", exercise.id).
          limit(BATCH_UPDATE_SIZE).pluck(:id)

        Submission::TestRun.where(id: ids).update_all(
          git_sha: new_git_sha,
          git_important_files_hash: new_git_important_files_hash,
          updated_at: Time.current
        )
        break if ids.length < BATCH_UPDATE_SIZE
      end
    end

    BATCH_UPDATE_SIZE = 1_000
    private_constant :BATCH_UPDATE_SIZE

    memoize
    def new_git_sha = exercise.git_sha

    memoize
    def new_git_slug = exercise.slug

    memoize
    def new_git_important_files_hash = exercise.git_important_files_hash
  end
end
