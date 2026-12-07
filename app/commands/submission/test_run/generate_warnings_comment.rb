# Turns the compiler warnings from a test run into one actionable comment,
# shown alongside the analyzer's comments. The test run gives us the first
# 20 warnings, and we add a line counting the rest. For example:
#
#   The Elixir compiler has produced some warnings about your code:
#
#   ```
#   warning: variable "x" is unused
#     lib/two_fer.ex:3:5
#   ```
class Submission::TestRun::GenerateWarningsComment
  include Mandate

  I18N_SCOPE = "commands.submission_test_run_generate_warnings_comment".freeze

  initialize_with :test_run

  def call
    return nil unless test_run.has_warnings?

    {
      type: :actionable,
      html: Markdown::Parse.(markdown)
    }
  end

  private
  def markdown
    [
      I18n.t("#{I18N_SCOPE}.intro", track: test_run.track.title),
      code_block,
      more_warnings
    ].compact.join("\n\n")
  end

  def code_block
    content = test_run.warnings.map { |warning| format_warning(warning) }.join("\n\n")

    # A message can contain backticks, so the fence needs more of them than
    # any run inside the content.
    longest_run = content.scan(/`+/).map(&:length).max.to_i
    fence = "`" * [3, longest_run + 1].max

    "#{fence}\n#{content}\n#{fence}"
  end

  def format_warning(warning)
    location = warning.values_at(:file, :line, :column).compact.join(":")
    return "warning: #{warning[:message]}" if location.blank?

    "warning: #{warning[:message]}\n  #{location}"
  end

  def more_warnings
    num_hidden = test_run.num_warnings - test_run.warnings.size
    return nil unless num_hidden.positive?

    I18n.t("#{I18N_SCOPE}.more_warnings", count: num_hidden)
  end
end
