class Solution::GenerateTestRunConfig
  include Mandate

  initialize_with :solution

  def call
    return nil unless track.runs_tests_in_browser?

    {
      files: exercise_repo.tooling_files
    }
  end

  private
  # The browser runner needs the exercise's own files (the test file, its
  # helpers, and .meta/config.json, which it reads to find the test file), as
  # well as what the student edits. They are only sent where they will be used:
  # for everyone else this is several more files in an already large payload.
  delegate :track, to: :solution

  memoize
  def exercise_repo = Git::Exercise.for_solution(solution)
end
