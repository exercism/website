# Turns the warnings and lints from a test run into one actionable comment,
# shown alongside the analyzer's comments. The test run gives us the first
# 20 of each, and we add a line counting the rest. For example:
#
#   Running the tests produced some warnings:
#
#   ```
#   warning: variable "x" is unused
#     lib/two_fer.ex:3:5
#   ```
#
#   The linter made some suggestions:
#
#   ```
#   SC2086 (info): Double quote to prevent globbing and word splitting.
#     two_fer.sh:5:19
#   ```
class Submission::TestRun::GenerateWarningsComment
  include Mandate

  I18N_SCOPE = "commands.submission_test_run_generate_warnings_comment".freeze

  initialize_with :test_run

  def call
    return nil unless test_run.has_warnings? || test_run.has_lints?

    {
      type: :actionable,
      html: Markdown::Parse.(markdown)
    }
  end

  private
  def markdown
    [warnings_section, lints_section].compact.join("\n\n")
  end

  def warnings_section
    return nil unless test_run.has_warnings?

    section(:warnings, test_run.warnings, test_run.num_warnings) { |warning| "warning: #{warning[:message]}" }
  end

  def lints_section
    return nil unless test_run.has_lints?

    section(:lints, test_run.lints, test_run.num_lints) { |lint| lint[:message] }
  end

  def section(key, items, num_items, &)
    num_hidden = num_items - items.size

    [
      I18n.t("#{I18N_SCOPE}.#{key}_intro"),
      code_block(items, &),
      (I18n.t("#{I18N_SCOPE}.more_#{key}", count: num_hidden) if num_hidden.positive?)
    ].compact.join("\n\n")
  end

  def code_block(items)
    content = items.map { |item| with_location(yield(item), item) }.join("\n\n")

    # A message can contain backticks, so the fence needs more of them than
    # any run inside the content.
    longest_run = content.scan(/`+/).map(&:length).max.to_i
    fence = "`" * [3, longest_run + 1].max

    "#{fence}\n#{content}\n#{fence}"
  end

  def with_location(text, item)
    location = item.values_at(:file, :start_line, :start_column).compact.join(":")
    return text if location.blank?

    "#{text}\n  #{location}"
  end
end
