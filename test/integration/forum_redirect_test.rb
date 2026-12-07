require "test_helper"

class ForumRedirectTest < ActionDispatch::IntegrationTest
  test "r/forum redirects to the forum on this site" do
    get "/r/forum"

    assert_redirected_to "/forum"
  end
end
