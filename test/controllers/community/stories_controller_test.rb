require "test_helper"

class Community::StoriesControllerTest < ActionDispatch::IntegrationTest
  test "index renders published stories for signed-out users" do
    published = create :community_story, :random, title: "A published story"
    scheduled = create :community_story, :random, title: "A scheduled story", published_at: Time.current + 1.day

    get community_stories_path

    assert_response :ok
    assert_includes response.body, published.title
    refute_includes response.body, scheduled.title
  end

  test "index renders for signed-in users" do
    create :community_story
    sign_in!(create(:user))

    get community_stories_path

    assert_response :ok
  end
end
