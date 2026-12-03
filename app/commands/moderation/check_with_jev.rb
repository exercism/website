# Asks Jev three questions about a piece of text in one request.
class Moderation::CheckWithJev
  include Mandate

  SPAM_THRESHOLD = 0.8
  ABUSE_THRESHOLD = 0.8
  INAPPROPRIATE_THRESHOLD = 0.8

  QUESTIONS = {
    spam: { text: "Is this spam or self-promotion?", threshold: SPAM_THRESHOLD },
    abuse: { text: "Is this abusive, harassing or hateful?", threshold: ABUSE_THRESHOLD },
    inappropriate: { text: "Is this otherwise inappropriate (sexual, violent, illegal or a scam)?",
                     threshold: INAPPROPRIATE_THRESHOLD }
  }.freeze

  # Raised when Jev does not answer in time or answers with an error.
  class Unavailable < RuntimeError; end

  initialize_with :text

  def call
    return Moderation::Result.not_flagged(scores:) unless flagged_question

    Moderation::Result.flagged(question: flagged_question, scores:)
  end

  memoize
  def flagged_question
    QUESTIONS.keys.find { |question| scores.fetch(question) >= QUESTIONS.fetch(question)[:threshold] }
  end

  # The HTTP call to Jev comes next. Until then every score is 0, so nothing is flagged.
  memoize
  def scores = QUESTIONS.keys.index_with { 0.0 }
end
