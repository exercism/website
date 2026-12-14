require "test_helper"

class Rosetta::GenerateOutputTest < ActiveSupport::TestCase
  test "asks Rosetta for the output and returns it" do
    submission = create :submission
    solution_files = { "bob.rb" => "code" }
    exercise_files = { ".meta/config.json" => "{}" }
    stub_rosetta!(snippet: { snippet: "code", version: 2 })
    Sentry.expects(:capture_message).never

    output = Rosetta::GenerateOutput.(submission, "snippet", solution_files, exercise_files)

    assert_equal({ "snippet" => "code", "version" => 2 }, output)
    assert_requested :post, Exercism.config.rosetta_url, body: {
      track_slug: submission.track.slug,
      exercise_slug: submission.exercise.slug,
      outputs: ["snippet"],
      solution_files:,
      exercise_files:
    }
  end

  test "reports an error that comes with an output" do
    submission = create :submission
    error = { "type" => "parse_error", "message" => "The code has a syntax error", "file" => "bob.rb", "line" => 1, "column" => 1 }
    stub_rosetta!(snippet: { snippet: "code", version: 2, error: })

    Sentry.expects(:capture_message).with(
      "Rosetta snippet for ruby: parse_error",
      level: :error,
      tags: { track: "ruby", exercise: submission.exercise.slug },
      extra: { error: }
    )

    output = Rosetta::GenerateOutput.(submission, "snippet", { "bob.rb" => "code" }, {})

    assert_equal "code", output["snippet"]
  end

  test "reports an error that comes in place of an output" do
    submission = create :submission
    error = { "type" => "internal_error", "message" => "One of the snippet's rules raised an error", "class" => "KeyError" }
    stub_rosetta!(snippet: { version: 2, error: })

    Sentry.expects(:capture_message).with("Rosetta snippet for ruby: internal_error KeyError", has_entries(extra: { error: }))

    output = Rosetta::GenerateOutput.(submission, "snippet", { "bob.rb" => "code" }, {})

    refute output.key?("snippet")
  end

  test "sends a solution of exactly the limit, counting the bytes of names and contents" do
    stub_rosetta!(snippet: { snippet: "code", version: 2 })
    solution_files = { "bob.rb" => "é" * 99_990, "a.rb" => "x" * 10 }
    assert_equal(Rosetta::GenerateOutput::MAX_SOLUTION_BYTES, solution_files.sum { |file| file.join.bytesize })

    assert_equal "code", Rosetta::GenerateOutput.(create(:submission), "snippet", solution_files, {})["snippet"]
  end

  test "doesn't send a solution over the limit" do
    solution_files = { "bob.rb" => "é" * 99_990, "a.rb" => "x" * 11 }

    assert_empty Rosetta::GenerateOutput.(create(:submission), "snippet", solution_files, {})
    assert_not_requested :post, Exercism.config.rosetta_url
  end
end
