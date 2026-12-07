# Works out the important files hash for an exercise that is moving to a new git sha.
#
# Solutions, submissions and test runs store the hash of the exercise version they
# were tested against, and we compare it to the exercise's hash to decide whether
# they are up to date. So the exercise's hash only moves on when solutions need
# their tests re-running. If the new commit can't change any test results (only
# docs changed, or the maintainer flagged the commit as changing nothing important),
# the exercise keeps its hash and everything tested against it stays up to date.
class Exercise::DetermineGitImportantFilesHash
  include Mandate

  initialize_with :exercise

  def call
    return old_hash if new_hash == old_hash
    return old_hash unless tests_need_rerunning?

    new_hash
  end

  private
  def tests_need_rerunning?
    return false if exercise.git_no_important_files_changed?

    Git::Exercise::CheckForTestableChangesBetweenVersions.(exercise, exercise.slug_was, exercise.git_sha_was)
  end

  memoize
  def new_hash = Git::GenerateHashForImportantExerciseFiles.(exercise)

  def old_hash = exercise.git_important_files_hash_was
end
