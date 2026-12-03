require "test_helper"

class Moderation::CheckWithJevTest < ActiveSupport::TestCase
  test "sends the text, the model and the three questions to Jev with the API key" do
    Moderation::CheckWithJev.("Hello")

    assert_requested(:post, Exercism.config.jev_api_url) do |request|
      body = JSON.parse(request.body)
      request.headers["Authorization"] == "Bearer #{Exercism.secrets.jev_api_key}" &&
        body["model"] == Exercism.config.jev_model &&
        body["state"] == "Hello" &&
        body["questions"].keys == %w[spam abuse inappropriate] &&
        body["questions"]["spam"]["type"] == "noul"
    end
  end

  test "passes text when every score is under its threshold" do
    stub_jev_scores!(spam: 0.79, abuse: 0.5, inappropriate: 0.0)

    result = Moderation::CheckWithJev.("Hello")

    assert result.passed?
    assert_equal({ spam: 0.79, abuse: 0.5, inappropriate: 0.0 }, result.scores)
  end

  test "flags the first question over its own threshold" do
    stub_jev_scores!(spam: 0.79, abuse: 0.8, inappropriate: 0.95)

    result = Moderation::CheckWithJev.("Hello")

    assert result.flagged?
    assert_equal :abuse, result.flagged_question
    assert_match(/abusive, harassing or hateful/, result.reason)
  end

  test "raises Unavailable when Jev times out" do
    stub_request(:post, Exercism.config.jev_api_url).to_timeout

    assert_raises(Moderation::CheckWithJev::Unavailable) { Moderation::CheckWithJev.("Hello") }
  end

  test "raises Unavailable when Jev answers with an error" do
    stub_request(:post, Exercism.config.jev_api_url).to_return(status: 500)

    assert_raises(Moderation::CheckWithJev::Unavailable) { Moderation::CheckWithJev.("Hello") }
  end

  test "raises Unavailable when Jev's answer can't be read" do
    stub_request(:post, Exercism.config.jev_api_url).to_return(status: 200, body: "not json")

    assert_raises(Moderation::CheckWithJev::Unavailable) { Moderation::CheckWithJev.("Hello") }
  end
end
