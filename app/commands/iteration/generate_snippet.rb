class Iteration::GenerateSnippet
  include Mandate

  queue_as :solution_processing

  initialize_with :iteration, retries_count: 0

  MAX_RETRIES = 3
  SnippetGeneratorTemporarilyUnavailable = Class.new(StandardError)

  def call
    # Sometimes the iteration might be deleted
    # before we get to the job. There *shouldn't* be
    # a DB race condition because of the way this is called
    # in Iteration::Create but if we see missing snippets,
    # that's probably worth investigating
    return unless iteration
    return if solution_files.empty?
    return unless output["snippet"]

    iteration.update_columns(snippet: output["snippet"], snippet_version: output["version"])
    Solution::UpdateSnippet.(iteration.solution)
  rescue JSON::GeneratorError => e
    # Silently drop things where we can't parse characters in the resulting JSON.
    # This is going to be down to unicode issues
    return if e.message.include?("Invalid Unicode")

    raise
  rescue RestClient::BadGateway, RestClient::ServiceUnavailable, RestClient::GatewayTimeout
    # This error is manually ignored on Sentry unless it escalates
    raise SnippetGeneratorTemporarilyUnavailable if retries_count >= MAX_RETRIES

    self.class.defer(iteration, retries_count: retries_count + 1, wait: rand(30..90))
  end

  private
  delegate :submission, to: :iteration

  memoize
  def output = Rosetta::GenerateOutput.(submission, "snippet", solution_files, exercise_files)

  # Some filenames start with "./", but the paths in the exercise's config never do.
  memoize
  def solution_files = submission.files.to_h { |file| [file.filename.delete_prefix("./"), file.content] }

  # Rosetta finds the solution's main file from the exercise's config.
  def exercise_files = { ".meta/config.json" => submission.exercise_repo.config.to_json }
end
