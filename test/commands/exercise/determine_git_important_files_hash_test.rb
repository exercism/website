require "test_helper"

class Exercise::DetermineGitImportantFilesHashTest < ActiveSupport::TestCase
  # The satellite exercise's history in the test repo, oldest first.
  BEFORE_FLAGGED_SHA = '719afc21a32801f9c7e75ce75ebb5bbcdd025019'.freeze
  FLAGGED_TESTS_CHANGE_SHA = 'cfd8cf31bb9c90fd9160c82db69556a47f7c2a54'.freeze
  TESTS_CHANGE_SHA = '13a73eb2f87254c30e7eea82a0f76f59111486aa'.freeze
  DOCS_CHANGE_SHA = '87448759c3f447c0a20db660b278a628e299e602'.freeze
  LATER_UNRELATED_SHA = '70714c7d1ac6504c00b8034723da59acb2fb74e7'.freeze

  test "keeps the hash when no important files changed" do
    exercise = create_satellite(DOCS_CHANGE_SHA)
    old_hash = exercise.git_important_files_hash

    Git::Exercise::CheckForTestableChangesBetweenVersions.expects(:call).never

    exercise.git_sha = LATER_UNRELATED_SHA

    assert_equal old_hash, Exercise::DetermineGitImportantFilesHash.(exercise)
  end

  test "keeps the hash when the commit is flagged as changing nothing important" do
    exercise = create_satellite(BEFORE_FLAGGED_SHA)
    old_hash = exercise.git_important_files_hash

    exercise.git_sha = FLAGGED_TESTS_CHANGE_SHA

    refute_equal old_hash, Git::GenerateHashForImportantExerciseFiles.(exercise)
    assert_equal old_hash, Exercise::DetermineGitImportantFilesHash.(exercise)
  end

  test "keeps the hash when only docs changed" do
    exercise = create_satellite(TESTS_CHANGE_SHA)
    old_hash = exercise.git_important_files_hash

    exercise.git_sha = DOCS_CHANGE_SHA

    refute_equal old_hash, Git::GenerateHashForImportantExerciseFiles.(exercise)
    assert_equal old_hash, Exercise::DetermineGitImportantFilesHash.(exercise)
  end

  test "uses the new files' hash when testable files changed" do
    exercise = create_satellite(FLAGGED_TESTS_CHANGE_SHA)
    old_hash = exercise.git_important_files_hash

    exercise.git_sha = TESTS_CHANGE_SHA

    new_hash = Exercise::DetermineGitImportantFilesHash.(exercise)
    refute_equal old_hash, new_hash
    assert_equal Git::GenerateHashForImportantExerciseFiles.(exercise), new_hash
  end

  test "compares against the previous sha when the hash was kept from an earlier one" do
    exercise = create_satellite(BEFORE_FLAGGED_SHA)
    kept_hash = exercise.git_important_files_hash
    exercise.update!(git_sha: FLAGGED_TESTS_CHANGE_SHA)
    assert_equal kept_hash, exercise.git_important_files_hash

    exercise.git_sha = TESTS_CHANGE_SHA

    assert_equal Git::GenerateHashForImportantExerciseFiles.(exercise), Exercise::DetermineGitImportantFilesHash.(exercise)
  end

  private
  def create_satellite(git_sha)
    create :practice_exercise, slug: 'satellite', git_sha:, git_important_files_hash: nil
  end
end
