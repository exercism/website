require "test_helper"

class Iteration::GenerateSnippetTest < ActiveJob::TestCase
  setup do
    @snippet = "Some generated snippet"
    stub_rosetta!(snippet: { snippet: @snippet, version: 2 })

    @submission = create :submission
    create :submission_file, submission: @submission, content: "Some source code"
  end

  test "snippet is updated for iteration and solution" do
    iteration = create :iteration, submission: @submission

    Iteration::GenerateSnippet.(iteration)

    assert_equal @snippet, iteration.reload.snippet
    assert_equal 2, iteration.snippet_version
    assert_equal @snippet, iteration.solution.reload.snippet
  end

  test "solution is updated if iteration is latest" do
    create :iteration, solution: @submission.solution
    latest_iteration = create :iteration, submission: @submission
    create :iteration, solution: @submission.solution, deleted_at: Time.current # Last iteration

    Iteration::GenerateSnippet.(latest_iteration)

    assert_equal @snippet, latest_iteration.reload.snippet
    assert_equal @snippet, latest_iteration.solution.reload.snippet
  end

  test "solution is not updated if iteration is not latest" do
    iteration = create :iteration, submission: @submission
    create :iteration, solution: @submission.solution

    Iteration::GenerateSnippet.(iteration)

    assert_equal @snippet, iteration.reload.snippet
    assert_nil iteration.solution.reload.snippet
  end

  test "solution is updated if iteration is published" do
    create :iteration, solution: @submission.solution
    iteration = create :iteration, submission: @submission
    create :iteration, solution: @submission.solution
    @submission.solution.update(published_iteration: iteration, published_at: Time.current)

    Iteration::GenerateSnippet.(iteration)

    assert_equal @snippet, iteration.reload.snippet
    assert_equal @snippet, iteration.solution.reload.snippet
  end

  test "solution is not updated if another iteration is published" do
    older_iteration = create :iteration, solution: @submission.solution
    iteration = create :iteration, submission: @submission
    create :iteration, solution: @submission.solution
    @submission.solution.update(published_iteration: older_iteration)

    Iteration::GenerateSnippet.(iteration)

    assert_equal @snippet, iteration.reload.snippet
    assert_nil iteration.solution.reload.snippet
  end

  test "silently drop unicode json errors" do
    iteration = create :iteration, submission: @submission

    RestClient.stubs(:post).raises(JSON::GeneratorError, "Invalid Unicode [fa ed fe 07 00]")

    Iteration::GenerateSnippet.(iteration)
  end

  test "requeues on bad gateway" do
    iteration = create :iteration, submission: @submission

    RestClient.stubs(:post).raises(RestClient::BadGateway)

    Iteration::GenerateSnippet.expects(:defer).with do |iter, **kwargs|
      iter == iteration && kwargs[:retries_count] == 1 && kwargs[:wait].between?(30, 90)
    end
    Iteration::GenerateSnippet.(iteration)
  end

  test "requeues on service unavailable" do
    iteration = create :iteration, submission: @submission

    RestClient.stubs(:post).raises(RestClient::ServiceUnavailable)

    Iteration::GenerateSnippet.expects(:defer).with do |iter, **kwargs|
      iter == iteration && kwargs[:retries_count] == 1 && kwargs[:wait].between?(30, 90)
    end
    Iteration::GenerateSnippet.(iteration)
  end

  test "requeues on gateway timeout" do
    iteration = create :iteration, submission: @submission

    RestClient.stubs(:post).raises(RestClient::GatewayTimeout)

    Iteration::GenerateSnippet.expects(:defer).with do |iter, **kwargs|
      iter == iteration && kwargs[:retries_count] == 1 && kwargs[:wait].between?(30, 90)
    end
    Iteration::GenerateSnippet.(iteration)
  end

  test "raises after max retries exhausted" do
    iteration = create :iteration, submission: @submission

    RestClient.stubs(:post).raises(RestClient::BadGateway)

    assert_raises Iteration::GenerateSnippet::SnippetGeneratorTemporarilyUnavailable do
      Iteration::GenerateSnippet.(iteration, retries_count: 3)
    end
  end

  test "cuts a long snippet to 1,500 characters" do
    snippet = Array.new(15) { "é" * 200 }.join("\n")
    stub_rosetta!(snippet: { snippet:, version: 2 })
    iteration = create :iteration, submission: @submission

    Iteration::GenerateSnippet.(iteration)

    assert_equal 1500, iteration.reload.snippet.length
    assert_equal snippet[0, 1500], iteration.snippet
    assert_equal snippet[0, 1500], iteration.solution.reload.snippet
  end

  test "stores the snippet of a file that doesn't parse" do
    stub_rosetta!(snippet: { snippet: @snippet, version: 2, error: { type: "parse_error" } })
    iteration = create :iteration, submission: @submission

    Iteration::GenerateSnippet.(iteration)

    assert_equal @snippet, iteration.reload.snippet
    assert_equal 2, iteration.snippet_version
  end

  test "keeps the stored snippet if Rosetta returns no snippet" do
    stub_rosetta!(snippet: { version: 2, error: { type: "internal_error" } })
    iteration = create :iteration, submission: @submission, snippet: "old snippet", snippet_version: 1
    iteration.solution.update!(snippet: "old snippet")

    Iteration::GenerateSnippet.(iteration)

    assert_equal "old snippet", iteration.reload.snippet
    assert_equal 1, iteration.snippet_version
    assert_equal "old snippet", iteration.solution.reload.snippet
  end

  test "sends every whole file and the exercise's config" do
    long_code = "é" * 25_000
    submission = create :submission
    create :submission_file, submission:, filename: "bob.rb", content: long_code
    create :submission_file, submission:, filename: "./src/helper.rb", content: "helper"
    iteration = create(:iteration, submission:)

    Iteration::GenerateSnippet.(iteration)

    assert_requested(:post, Exercism.config.rosetta_url) do |request|
      body = JSON.parse(request.body)
      config = JSON.parse(body["exercise_files"][".meta/config.json"])

      assert_equal ["snippet"], body["outputs"]
      assert_equal({ "bob.rb" => long_code, "src/helper.rb" => "helper" }, body["solution_files"])
      assert_equal submission.exercise_repo.solution_filepaths, config["files"]["solution"]
    end
  end

  test "crops the main file of a solution that is too large for Rosetta" do
    Git::Exercise.any_instance.stubs(solution_filepaths: ["missing.rb", "src/main.rb"])
    submission = create :submission
    create :submission_file, submission:, filename: "a.rb", content: "helper"
    create :submission_file, submission:, filename: "./src/main.rb", content: "# comment\n#{"#{"é" * 300}\n" * 1000}"
    iteration = create :iteration, submission:, snippet: "old snippet", snippet_version: 1

    Iteration::GenerateSnippet.(iteration)

    expected = ["# comment", *Array.new(14, "é" * 200)].join("\n")[0, 1500]
    assert_equal expected, iteration.reload.snippet
    assert_nil iteration.snippet_version
    assert_equal expected, iteration.solution.reload.snippet
    assert_not_requested :post, Exercism.config.rosetta_url
  end

  test "crops a large file to its first 15 lines" do
    submission = create :submission
    create :submission_file, submission:, content: "line\n" * 50_000
    iteration = create(:iteration, submission:)

    Iteration::GenerateSnippet.(iteration)

    assert_equal Array.new(15, "line").join("\n"), iteration.reload.snippet
  end

  test "crops the first file by name if a large solution has none of the exercise's files" do
    Git::Exercise.any_instance.stubs(solution_filepaths: ["missing.rb"])
    submission = create :submission
    create :submission_file, submission:, filename: "b.rb", content: "x" * 200_000
    create :submission_file, submission:, filename: "a.rb", content: "first by name"
    iteration = create(:iteration, submission:)

    Iteration::GenerateSnippet.(iteration)

    assert_equal "first by name", iteration.reload.snippet
  end

  test "doesn't call Rosetta for an iteration with no files" do
    iteration = create :iteration, submission: create(:submission)

    Iteration::GenerateSnippet.(iteration)

    assert_not_requested :post, Exercism.config.rosetta_url
    assert_nil iteration.reload.snippet
  end
end
