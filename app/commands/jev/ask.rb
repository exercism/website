# Sends Jev a state and its questions in one request, and returns Jev's answers keyed by question.
class Jev::Ask
  include Mandate

  # Raised when Jev does not answer in time or answers with an error.
  class Unavailable < RuntimeError; end

  initialize_with :state, :questions, timeout: Mandate::NO_DEFAULT

  def call
    JSON.parse(response.body).fetch("answers")
  rescue JSON::ParserError, KeyError, TypeError => e
    raise Unavailable, "Jev sent an answer we couldn't read: #{e.message}"
  end

  private
  def response
    RestClient::Request.execute(
      method: :post,
      url: Exercism.config.jev_api_url,
      payload: { model: Exercism.config.jev_model, state:, questions: }.to_json,
      headers: { authorization: "Bearer #{Exercism.secrets.jev_api_key}", content_type: :json },
      timeout:
    )
  rescue RestClient::Exception, SystemCallError, SocketError => e
    raise Unavailable, "Jev didn't answer: #{e.message}"
  end
end
