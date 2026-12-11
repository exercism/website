require "test_helper"

class ForumRedirectTest < ActionDispatch::IntegrationTest
  test "r/forum redirects to the forum on this site" do
    get "/r/forum"

    assert_redirected_to Exercism::Routes.forum_root_url
  end

  test "r/forum redirects to the old forum until the forum opens" do
    close_forum!

    get "/r/forum"

    assert_redirected_to "https://forum.exercism.org"
  end
end
