class Iteration::GenerateSnippet
  include Mandate

  queue_as :solution_processing

  initialize_with :iteration, retries_count: 0

  MAX_RETRIES = 3
  MAX_LINES = 15
  MAX_LINE_LENGTH = 200
  # The snippet columns hold 1,500 characters.
  MAX_SNIPPET_LENGTH = 1500
  SnippetGeneratorTemporarilyUnavailable = Class.new(StandardError)

  def call
    # Sometimes the iteration might be deleted
    # before we get to the job. There *shouldn't* be
    # a DB race condition because of the way this is called
    # in Iteration::Create but if we see missing snippets,
    # that's probably worth investigating
    return unless iteration
    return if solution_files.empty?
    return unless snippet

    iteration.update_columns(snippet:, snippet_version: output["version"])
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

  # Picks and crops the main file as Rosetta does for a file it can't parse.
  def cropped_main_file
    filename = submission.exercise_repo.solution_filepaths.find { |path| solution_files.key?(path) } || solution_files.keys.min
    solution_files[filename].each_line(chomp: true).first(MAX_LINES).map { |line| line[0, MAX_LINE_LENGTH] }.join("\n")
  end

  # The output is empty if the solution is too large for Rosetta.
  memoize
  def snippet = (output.empty? ? cropped_main_file : output["snippet"])&.slice(0, MAX_SNIPPET_LENGTH)

  memoize
  def output = Rosetta::GenerateOutput.(submission, "snippet", solution_files, exercise_files)

  # Some filenames start with "./", but the paths in the exercise's config never do.
  memoize
  def solution_files = submission.files.to_h { |file| [file.filename.delete_prefix("./"), file.content] }

  # Rosetta finds the solution's main file from the exercise's config.
  def exercise_files = { ".meta/config.json" => submission.exercise_repo.config.to_json }
end
