require "test_helper"

class ForumRedirectTest < ActionDispatch::IntegrationTest
  test "r/forum redirects to the forum on this site" do
    get "/r/forum"

    assert_redirected_to Exercism::Routes.forum_root_url
  end
end
