require "test_helper"

class InertiaRailsInitializerTest < ActiveSupport::TestCase
  test "props get camelCase keys, as humps gives the esbuild islands" do
    props = {
      "content_html" => "<p>Hi</p>",
      "links" => { "api_url" => "/api", "mentoring_request" => "/request" },
      "submissions" => [{ "test_run_status" => "pass" }]
    }

    expected = {
      "contentHtml" => "<p>Hi</p>",
      "links" => { "apiUrl" => "/api", "mentoringRequest" => "/request" },
      "submissions" => [{ "testRunStatus" => "pass" }]
    }
    assert_equal expected, InertiaRails.configuration.prop_transformer(props:)
  end
end
