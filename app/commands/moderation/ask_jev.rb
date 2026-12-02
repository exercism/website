# Asks Jev three questions about a piece of text in one request.
class Moderation::AskJev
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

  # scores maps each question to a score from 0 to 1.
  # flagged_question is the key of the first question over its threshold, or nil.
  Result = Struct.new(:scores, :flagged_question) do
    def flagged? = flagged_question.present?

    def reason
      "Jev flagged this: #{QUESTIONS.fetch(flagged_question)[:text]} (score #{scores.fetch(flagged_question)})" if flagged?
    end
  end

  initialize_with :text

  def call
    scores = request_scores
    flagged_question = QUESTIONS.keys.find { |question| scores.fetch(question) >= QUESTIONS.fetch(question)[:threshold] }

    Result.new(scores, flagged_question)
  end

  # The HTTP call to Jev comes next. Until then every score is 0, so nothing is flagged.
  def request_scores
    QUESTIONS.keys.index_with { 0.0 }
  end
end
