# No code looks up test runs by git_sha, so this index only served lookups by
# submission_id. index_submission_test_run_on_submission_id_and_gifh also
# starts with submission_id and serves those at the same cost, and dropping
# this one frees 6.2 GB. It was dropped on production by hand:
#
#   DROP INDEX CONCURRENTLY "submissions-test-runs-git-optimiser-3";
class RemoveSubmissionTestRunsGitShaIndex < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    remove_index :submission_test_runs, name: "submissions-test-runs-git-optimiser-3",
      algorithm: :concurrently, if_exists: true
  end

  def down
    return if Rails.env.production?

    add_index :submission_test_runs, %i[submission_id git_sha], name: "submissions-test-runs-git-optimiser-3",
      algorithm: :concurrently, if_not_exists: true
  end
end
