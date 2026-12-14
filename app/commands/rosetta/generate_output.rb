# Asks Rosetta (https://github.com/exercism/rosetta) for one output, such as
# "snippet", and reports any error in it to Sentry. Returns the output, such as
# { "snippet" => "...", "version" => 2 }. An output can hold an error as well
# as, or in place of, what was asked for.
class Rosetta::GenerateOutput
  include Mandate

  initialize_with :submission, :name, :solution_files, :exercise_files

  # Request bodies over 1 MB get a 413.
  MAX_BODY_BYTES = 1_000_000

  def call
    return {} if request_body.bytesize > MAX_BODY_BYTES

    report_error!

    output
  end

  private
  delegate :track, :exercise, to: :submission

  def report_error!
    return unless error

    Sentry.capture_message(
      "Rosetta #{name} for #{track.slug}: #{error.values_at('type', 'class').compact.join(' ')}",
      level: :error,
      tags: { track: track.slug, exercise: exercise.slug },
      extra: { error: }
    )
  end

  memoize
  def output
    response = RestClient.post(Exercism.config.rosetta_url, request_body, { content_type: :json, accept: :json })
    JSON.parse(response.body).fetch(name)
  end

  memoize
  def request_body
    {
      track_slug: track.slug,
      exercise_slug: exercise.slug,
      outputs: [name],
      solution_files:,
      exercise_files:
    }.to_json
  end

  def error = output["error"]
end
