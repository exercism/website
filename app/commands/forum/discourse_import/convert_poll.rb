# Turns the inside of a Discourse [poll] block into markdown that shows the
# options and their final results, marked as a closed poll from the old forum:
#
#   **Poll from the old forum (closed)**
#
#   Which track next?
#
#   - Rust: 3 votes (60%)
#   - Go: 2 votes (40%)
#
#   5 people voted.
#
# `poll` is the poll's row with its options (see
# Forum::DiscourseImport::Source#polls). Without one, the options come from
# the block's list and have no results. A percentage is of the people who
# voted, as Discourse shows it, so in a poll with several choices they can add
# up to more than 100%. A poll whose results only staff could see shows its
# options only.
class Forum::DiscourseImport::ConvertPoll
  include Mandate

  initialize_with :body, :poll

  def call
    [HEADING, title, options.join("\n"), voters].compact_blank.join("\n\n")
  end

  private
  def title = body_lines.filter_map { |line| line[TITLE, 1] }.first

  def options
    return block_options.map { |option| "- #{option}" } if poll.nil?

    poll[:options].map do |option|
      text = option_text(option[:html])
      show_results? ? "- #{text}: #{pluralize(option[:votes], 'vote')} (#{percentage(option[:votes])}%)" : "- #{text}"
    end
  end

  def voters
    return unless poll && show_results?

    poll[:voters] == 1 ? "1 person voted." : "#{poll[:voters]} people voted."
  end

  def show_results? = poll[:results] != STAFF_ONLY_RESULTS

  def percentage(votes) = poll[:voters].to_i.zero? ? 0 : (votes * 100.0 / poll[:voters]).round

  def pluralize(count, word) = "#{count} #{count == 1 ? word : word.pluralize}"

  def block_options = body_lines.filter_map { |line| line[OPTION, 1] }

  def body_lines = body.to_s.lines.map(&:strip)

  # Discourse keeps each option as HTML. Emoji are images with the shortcode
  # as their alt text, which ConvertMarkdown then turns into the emoji.
  def option_text(html)
    text = html.to_s.gsub(EMOJI_IMAGE) { ::Regexp.last_match(1) }.gsub(/<[^>]*>/, "")
    CGI.unescapeHTML(text).squish
  end

  HEADING = "**Poll from the old forum (closed)**".freeze
  TITLE = /\A#+\s+(.+)\z/
  OPTION = /\A(?:[*+-]|\d+[.)])\s+(.+)\z/
  EMOJI_IMAGE = /<img[^>]*\balt="([^"]*)"[^>]*>/
  # polls.results: always (0), on_vote (1), on_close (2) and staff_only (3).
  STAFF_ONLY_RESULTS = 3
  private_constant :HEADING, :TITLE, :OPTION, :EMOJI_IMAGE, :STAFF_ONLY_RESULTS
end
