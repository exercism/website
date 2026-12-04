# The outcome of asking Jev about a piece of text.
# - passed: Jev checked it and found nothing.
# - flagged: Jev scored one question over its threshold.
# - unavailable: Jev didn't answer, so the text goes through the normal check later.
# scores maps each question to a score from 0 to 1.
class Moderation::Result
  VERDICTS = { spam: "spam", abuse: "abusive", inappropriate: "inappropriate", offtopic: "off-topic" }.freeze

  STATUSES = %i[passed flagged unavailable].freeze

  attr_reader :status, :scores, :flagged_question

  def self.passed(scores:) = new(:passed, scores:)
  def self.flagged(question:, scores:) = new(:flagged, scores:, flagged_question: question)
  def self.unavailable = new(:unavailable)

  def initialize(status, scores: {}, flagged_question: nil)
    raise ArgumentError, "Unknown status: #{status}" unless STATUSES.include?(status)

    @status = status
    @scores = scores
    @flagged_question = flagged_question
  end

  STATUSES.each do |name|
    define_method("#{name}?") { status == name }
  end

  # A Jev result says why content needs a moderator, in the same way as a Moderation::Report.
  def source = :jev
  def report? = false
  def reporter = nil

  # The score of the question that Jev flagged.
  def score
    return unless flagged?

    scores.fetch(flagged_question)
  end

  def reason
    return unless flagged?

    "Our classifier flagged this as #{VERDICTS.fetch(flagged_question)} (score #{score})"
  end
end
