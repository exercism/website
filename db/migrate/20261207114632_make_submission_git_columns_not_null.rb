# Every submission and test run stores the git sha and important files hash
# it was tested against, so these columns never hold NULL. On production this
# was applied by hand, in a form that never scans a table while holding an
# ACCESS EXCLUSIVE lock (VALIDATE CONSTRAINT scans under a lock that allows
# reads and writes, and SET NOT NULL then uses the valid constraint):
#
#   ALTER TABLE submissions ADD CONSTRAINT submissions_git_important_files_hash_not_null CHECK (git_important_files_hash IS NOT NULL) NOT VALID;
#   ALTER TABLE submissions VALIDATE CONSTRAINT submissions_git_important_files_hash_not_null;
#   ALTER TABLE submissions ALTER COLUMN git_important_files_hash SET NOT NULL;
#   ALTER TABLE submissions DROP CONSTRAINT submissions_git_important_files_hash_not_null;
#
#   ALTER TABLE submission_test_runs ADD CONSTRAINT submission_test_runs_git_important_files_hash_not_null CHECK (git_important_files_hash IS NOT NULL) NOT VALID;
#   ALTER TABLE submission_test_runs VALIDATE CONSTRAINT submission_test_runs_git_important_files_hash_not_null;
#   ALTER TABLE submission_test_runs ALTER COLUMN git_important_files_hash SET NOT NULL;
#   ALTER TABLE submission_test_runs DROP CONSTRAINT submission_test_runs_git_important_files_hash_not_null;
#
#   ALTER TABLE submission_test_runs ADD CONSTRAINT submission_test_runs_git_sha_not_null CHECK (git_sha IS NOT NULL) NOT VALID;
#   ALTER TABLE submission_test_runs VALIDATE CONSTRAINT submission_test_runs_git_sha_not_null;
#   ALTER TABLE submission_test_runs ALTER COLUMN git_sha SET NOT NULL;
#   ALTER TABLE submission_test_runs DROP CONSTRAINT submission_test_runs_git_sha_not_null;
class MakeSubmissionGitColumnsNotNull < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    change_column_null :submissions, :git_important_files_hash, false
    change_column_null :submission_test_runs, :git_important_files_hash, false
    change_column_null :submission_test_runs, :git_sha, false
  end
end
