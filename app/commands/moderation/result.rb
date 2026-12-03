# The outcome of checking a piece of text.
# - passed: Jev checked it and found nothing.
# - flagged: Jev scored one question over its threshold.
# - skipped: the author doesn't need checking.
# - unavailable: Jev didn't answer, so the text goes through the normal check later.
# scores maps each question to a score from 0 to 1.
class Moderation::Result
  STATUSES = %i[passed flagged skipped unavailable].freeze

  attr_reader :status, :scores, :flagged_question

  def self.passed(scores:) = new(:passed, scores:)
  def self.flagged(question:, scores:) = new(:flagged, scores:, flagged_question: question)
  def self.skipped = new(:skipped)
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

  # The status that the first post of a mentor gets when this is the result of its inline check.
  def initial_status
    case status
    when :passed then :checked
    when :skipped then :skipped
    else :unclassified
    end
  end

  def reason
    return unless flagged?

    "Jev flagged this: #{Moderation::CheckWithJev::QUESTIONS.fetch(flagged_question)[:text]} (score #{scores.fetch(flagged_question)})"
  end
end
