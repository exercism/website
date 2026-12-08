require "test_helper"

class Submission::TestRun::GenerateWarningsCommentTest < ActiveSupport::TestCase
  test "returns nil without warnings" do
    test_run = create :submission_test_run

    assert_nil Submission::TestRun::GenerateWarningsComment.(test_run)
  end

  test "formats each warning with its location" do
    warnings = [
      { message: 'variable "x" is unused', file: "lib/two_fer.ex", start_line: 3, start_column: 5, end_line: 3, end_column: 6 },
      { message: "no column", file: "lib/two_fer.ex", start_line: 7 },
      { message: "no location" }
    ]
    test_run = create_test_run(warnings)

    comment = Submission::TestRun::GenerateWarningsComment.(test_run)

    expected_markdown = <<~MARKDOWN.strip
      Running the tests produced some warnings:

      ```
      warning: variable "x" is unused
        lib/two_fer.ex:3:5

      warning: no column
        lib/two_fer.ex:7

      warning: no location
      ```
    MARKDOWN
    assert_equal :actionable, comment[:type]
    assert_equal Markdown::Parse.(expected_markdown), comment[:html]
  end

  test "shows the first 20 warnings and counts the rest" do
    test_run = create_test_run((1..23).map { |i| { message: "warning #{i}" } })

    html = Submission::TestRun::GenerateWarningsComment.(test_run)[:html]

    assert_includes html, "warning: warning 20"
    refute_includes html, "warning: warning 21"
    assert_includes html, "…and 3 more warnings."
  end

  test "uses the singular when one warning is hidden" do
    test_run = create_test_run((1..21).map { |i| { message: "warning #{i}" } })

    html = Submission::TestRun::GenerateWarningsComment.(test_run)[:html]

    assert_includes html, "…and 1 more warning."
  end

  test "lengthens the fence when a message contains backticks" do
    test_run = create_test_run([{ message: "a ``` b" }])

    html = Submission::TestRun::GenerateWarningsComment.(test_run)[:html]

    assert_includes html, "warning: a ``` b"
    assert_equal 1, html.scan("<pre").size
  end

  test "escapes html in messages" do
    test_run = create_test_run([{ message: "<script>alert(1)</script>" }])

    html = Submission::TestRun::GenerateWarningsComment.(test_run)[:html]

    refute_includes html, "<script>"
    assert_includes html, "&lt;script&gt;"
  end

  test "formats lints after the warnings" do
    lints = [
      { message: "SC2086 (info): Double quote to prevent globbing and word splitting.", file: "two_fer.sh", start_line: 5,
        start_column: 19 }
    ]
    test_run = create_test_run([{ message: "no location" }], lints:)

    comment = Submission::TestRun::GenerateWarningsComment.(test_run)

    expected_markdown = <<~MARKDOWN.strip
      Running the tests produced some warnings:

      ```
      warning: no location
      ```

      The linter made some suggestions:

      ```
      SC2086 (info): Double quote to prevent globbing and word splitting.
        two_fer.sh:5:19
      ```
    MARKDOWN
    assert_equal :actionable, comment[:type]
    assert_equal Markdown::Parse.(expected_markdown), comment[:html]
  end

  test "formats lints without warnings" do
    test_run = create_test_run([], lints: (1..21).map { |i| { message: "lint #{i}" } })

    html = Submission::TestRun::GenerateWarningsComment.(test_run)[:html]

    refute_includes html, "Running the tests produced some warnings:"
    assert_includes html, "The linter made some suggestions:"
    assert_includes html, "lint 20"
    refute_includes html, "lint 21"
    assert_includes html, "…and 1 more suggestion."
  end

  private
  def create_test_run(warnings, lints: [])
    create :submission_test_run, raw_results: { version: 3, status: "pass", tests: [], warnings:, lints: }
  end
end
