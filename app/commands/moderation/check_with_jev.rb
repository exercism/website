# Asks Jev three questions about a piece of text in one request.
# The type says where the text was written, and replying_to is the post it answers, if any.
class Moderation::CheckWithJev
  include Mandate

  SPAM_THRESHOLD = 0.8
  ABUSE_THRESHOLD = 0.8
  INAPPROPRIATE_THRESHOLD = 0.8

  QUESTIONS = {
    spam: {
      text: "Is this likely spam or self-promotion rather than a genuine post for where it was written? " \
            "Especially consider any links that are included. Are they relevant to a coding education/community platform?",
      threshold: SPAM_THRESHOLD
    },
    abuse: { text: "Is this abusive, harassing or hateful?", threshold: ABUSE_THRESHOLD },
    inappropriate: { text: "Is this otherwise inappropriate for where it was written (sexual, violent, illegal or a scam)?",
                     threshold: INAPPROPRIATE_THRESHOLD }
  }.freeze

  # Raised when Jev does not answer in time or answers with an error.
  class Unavailable < RuntimeError; end

  # Jev usually answers in about 0.2 seconds, and a mentor's first post waits for it.
  TIMEOUT_SECONDS = 2

  # Where each type of content is written, for the context Jev is given.
  PLACES = {
    mentoring_post: "a post in a private mentoring discussion between a student and a volunteer mentor",
    mentoring_first_reply: "a mentor's first reply to a student's request for mentoring",
    mentoring_request: "a student's request for mentoring on one of their solutions",
    solution_comment: "a comment on someone's published solution"
  }.freeze

  REPLYING_TO_LENGTH = 2000

  initialize_with :text, type: Mandate::NO_DEFAULT, replying_to: nil

  def call
    raise ArgumentError, "Unknown type of content: #{type}" unless PLACES.key?(type)
    return Moderation::Result.passed(scores:) unless flagged_question

    Moderation::Result.flagged(question: flagged_question, scores:)
  end

  private
  memoize
  def flagged_question
    QUESTIONS.keys.find { |question| scores.fetch(question) >= QUESTIONS.fetch(question)[:threshold] }
  end

  # Jev answers each question with a score from 0 to 1.
  memoize
  def scores
    QUESTIONS.keys.index_with { |question| answers.fetch(question.to_s).fetch("noul").to_f }
  rescue KeyError, TypeError => e
    raise Unavailable, "Jev sent an answer we couldn't read: #{e.message}"
  end

  memoize
  def answers
    JSON.parse(response.body).fetch("answers")
  rescue JSON::ParserError, KeyError, TypeError => e
    raise Unavailable, "Jev sent an answer we couldn't read: #{e.message}"
  end

  memoize
  def response
    RestClient::Request.execute(
      method: :post,
      url: Exercism.config.jev_api_url,
      payload: request_body.to_json,
      headers: { authorization: "Bearer #{Exercism.secrets.jev_api_key}", content_type: :json },
      timeout: TIMEOUT_SECONDS
    )
  rescue RestClient::Exception, SystemCallError, SocketError => e
    raise Unavailable, "Jev didn't answer: #{e.message}"
  end

  def request_body
    {
      model: Exercism.config.jev_model,
      state:,
      questions: QUESTIONS.transform_values { |question| { type: "noul", instructions: question[:text] } }
    }
  end

  def context
    "This is #{PLACES.fetch(type)} on Exercism, a website for learning to program. " \
      "The author is relatively new to the site. " \
      "You are assessing whether it is valid, or in some way malicious or inappropriate, for where it was written."
  end

  def state = { context:, replying_to: replying_to&.truncate(REPLYING_TO_LENGTH), post: text }.compact
end
