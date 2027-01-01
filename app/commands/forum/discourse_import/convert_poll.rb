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

  # Replace each emoji image with its alt text, because Discourse stores emoji in options as images of the shortcode.
  def option_text(html)
    text = html.to_s.gsub(EMOJI_IMAGE) { ::Regexp.last_match(1) }.gsub(/<[^>]*>/, "")
    CGI.unescapeHTML(text).squish
  end

  HEADING = "**Poll from the old forum (closed)**".freeze
  TITLE = /\A#+\s+(.+)\z/
  OPTION = /\A(?:[*+-]|\d+[.)])\s+(.+)\z/
  EMOJI_IMAGE = /<img[^>]*\balt="([^"]*)"[^>]*>/
  STAFF_ONLY_RESULTS = 3
  private_constant :HEADING, :TITLE, :OPTION, :EMOJI_IMAGE, :STAFF_ONLY_RESULTS
end
