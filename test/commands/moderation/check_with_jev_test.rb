require "test_helper"

class Moderation::CheckWithJevTest < ActiveSupport::TestCase
  test "sends the text, the model and the three questions to Jev with the API key" do
    Moderation::CheckWithJev.("Hello", type: :solution_comment)

    assert_requested(:post, Exercism.config.jev_api_url) do |request|
      body = JSON.parse(request.body)
      request.headers["Authorization"] == "Bearer #{Exercism.secrets.jev_api_key}" &&
        body["model"] == Exercism.config.jev_model &&
        body["state"]["post"] == "Hello" && body["state"]["context"].include?("a comment on someone's published solution") &&
        body["questions"].keys == %w[spam abuse inappropriate offtopic] &&
        body["questions"]["spam"]["type"] == "noul"
    end
  end

  test "passes text when every score is under its threshold" do
    stub_jev_scores!(spam: 0.79, abuse: 0.5, inappropriate: 0.0, offtopic: 0.1)

    result = Moderation::CheckWithJev.("Hello", type: :solution_comment)

    assert result.passed?
    assert_equal({ spam: 0.79, abuse: 0.5, inappropriate: 0.0, offtopic: 0.1 }, result.scores)
  end

  test "flags the first question over its own threshold" do
    stub_jev_scores!(spam: 0.79, abuse: 0.8, inappropriate: 0.95, offtopic: 0.0)

    result = Moderation::CheckWithJev.("Hello", type: :solution_comment)

    assert result.flagged?
    assert_equal :abuse, result.flagged_question
    assert_equal "Our classifier flagged this as abusive (score 0.8)", result.reason
  end

  test "raises Unavailable when Jev times out" do
    stub_request(:post, Exercism.config.jev_api_url).to_timeout

    assert_raises(Moderation::CheckWithJev::Unavailable) { Moderation::CheckWithJev.("Hello", type: :solution_comment) }
  end

  test "raises Unavailable when Jev answers with an error" do
    stub_request(:post, Exercism.config.jev_api_url).to_return(status: 500)

    assert_raises(Moderation::CheckWithJev::Unavailable) { Moderation::CheckWithJev.("Hello", type: :solution_comment) }
  end

  test "raises Unavailable when Jev's answer can't be read" do
    stub_request(:post, Exercism.config.jev_api_url).to_return(status: 200, body: "not json")

    assert_raises(Moderation::CheckWithJev::Unavailable) { Moderation::CheckWithJev.("Hello", type: :solution_comment) }
  end

  test "includes the post being replied to" do
    Moderation::CheckWithJev.("Thanks!", type: :mentoring_post, replying_to: "How about a hash?")

    assert_requested(:post, Exercism.config.jev_api_url) do |request|
      state = JSON.parse(request.body)["state"]
      state["replying_to"] == "How about a hash?" && state["context"].include?("private mentoring discussion")
    end
  end

  test "rejects an unknown type" do
    assert_raises(ArgumentError) { Moderation::CheckWithJev.("Hello", type: :tweet) }
  end

  test "includes the thread title" do
    Moderation::CheckWithJev.("Thanks!", type: :forum_reply, thread_title: "HTML/CSS new language request")

    assert_requested(:post, Exercism.config.jev_api_url) do |request|
      JSON.parse(request.body)["state"]["thread_title"] == "HTML/CSS new language request"
    end
  end

  test "flags off-topic text" do
    stub_jev_scores!(spam: 0.3, abuse: 0.0, inappropriate: 0.0, offtopic: 0.94)

    result = Moderation::CheckWithJev.("All about the name Deepak", type: :forum_reply, thread_title: "HTML/CSS new language request")

    assert_equal :offtopic, result.flagged_question
  end

  test "describes each type of content in the context" do
    Moderation::CheckWithJev::PLACES.each_key do |type|
      Moderation::CheckWithJev.("Hello", type:)

      assert_requested(:post, Exercism.config.jev_api_url) do |request|
        JSON.parse(request.body)["state"]["context"].include?(Moderation::CheckWithJev::PLACES.fetch(type))
      end
    end
  end
end
