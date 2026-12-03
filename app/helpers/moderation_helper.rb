# Copy for the moderation pages.
module ModerationHelper
  JEV_VERDICTS = { "spam" => "spam", "abuse" => "abusive", "inappropriate" => "inappropriate" }.freeze
  TRUST_LEVELS = {
    untrusted: "Untrusted. Their posts are hidden until Jev passes them.",
    maturing: "Maturing. Their posts show while Jev checks them.",
    trusted: "Trusted. Their posts are not checked."
  }.freeze

  def trust_level_description(user) = TRUST_LEVELS.fetch(user.trust_level)

  # "bob has made 3 reports. 1 was dismissed."
  def reporter_history(reporter, made:, dismissed:)
    "#{reporter.handle} has made #{pluralize(made, 'report')}. #{reports_dismissed_sentence(dismissed)}"
  end

  # Why a post needs a decision: "Reported by bob: Rude" or "Jev flagged this as spam (score 0.93)."
  def post_item_reason(item)
    return safe_join(["Reported by ", profile_link(item.reporter), ": ", item.reason]) if item.reporter
    return "Jev flagged this as #{jev_verdict(item)}." if item.from_jev?

    item.reason
  end

  # Why a user needs a decision. The record is the one that caused the item, if we could find it.
  # "bob reported a solution comment by alice: Rude" or "Jev flagged a mentoring post that alice wrote as spam (score 0.93)."
  def user_item_reason(item, record)
    handle = item.user.handle
    thing = record ? "a #{record.moderation_label.downcase}" : "a post"

    return safe_join([profile_link(item.reporter), " reported #{thing} by #{handle}: ", item.reason]) if item.reporter
    return item.reason unless item.from_jev?
    return "Jev flagged #{thing} that #{handle} wrote as #{jev_verdict(item)}." if record

    "Jev flagged #{handle}'s first reply to a mentoring request as #{jev_verdict(item)}."
  end

  # What the flagged text was. Jev checks a mentor's first reply before it is saved, so that text has no record.
  def flagged_text_label(item, record)
    return record.moderation_label if record
    return "First reply to a mentoring request" if item.from_jev?

    "Post"
  end

  # "3 mentoring posts, 1 solution comment and 0 mentoring requests"
  def content_counts_sentence(counts)
    counts.map { |label, count| pluralize(count, label.downcase) }.to_sentence
  end

  private
  def profile_link(user) = link_to(user.handle, Exercism::Routes.profile_path(user.handle))

  # The item's reason ends with the score that Jev gave, such as "(score 0.93)".
  def jev_verdict(item)
    [JEV_VERDICTS.fetch(item.flagged_question, "a problem"), item.reason.to_s[/\(score [\d.]+\)/]].compact.join(" ")
  end

  def reports_dismissed_sentence(dismissed)
    return "None were dismissed." if dismissed.zero?
    return "1 was dismissed." if dismissed == 1

    "#{dismissed} were dismissed."
  end
end
