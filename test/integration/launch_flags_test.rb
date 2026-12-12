require "test_helper"

# The forum and private messages stay closed in production until an admin
# opens each one at /admin/site_settings.
class LaunchFlagsTest < ActionDispatch::IntegrationTest
  test "a closed forum is a 404 to everyone but admins" do
    close_forum!
    thread = create :forum_thread

    get forum_root_path
    assert_response :not_found
    get forum_thread_path(thread.slug, thread)
    assert_response :not_found

    sign_in!
    get forum_root_path
    assert_response :not_found

    sign_in!(create(:user, :admin))
    get forum_root_path
    assert_response :ok
    get forum_thread_path(thread.slug, thread)
    assert_response :ok
  end

  test "a closed forum's API is a 404 to everyone but admins" do
    close_forum!

    get api_forum_threads_path, as: :json
    assert_response :not_found

    get api_forum_posts_path, headers: auth_headers(create(:user)), as: :json
    assert_response :not_found
    assert_equal "resource_not_found", response.parsed_body.dig("error", "type")

    sign_out :user
    get api_forum_posts_path, headers: auth_headers(create(:user, :system)), as: :json
    assert_response :not_found

    sign_out :user
    get api_forum_posts_path, headers: auth_headers(create(:user, :admin)), as: :json
    assert_response :ok
  end

  test "closed messages are a 404 to everyone but admins" do
    close_messages!
    user = create :user
    conversation = create :conversation, users: [user, create(:user)]

    get conversations_path
    assert_response :not_found

    sign_in!(user)
    get conversations_path
    assert_response :not_found
    get conversation_path(conversation)
    assert_response :not_found

    sign_in!(create(:user, :admin))
    get conversations_path
    assert_response :ok
  end

  test "closed messages' API is a 404 to everyone but admins" do
    close_messages!
    user = create :user
    conversation = create :conversation, users: [user, create(:user)]

    get api_conversations_path, as: :json
    assert_response :not_found

    get api_conversations_path, headers: auth_headers(user), as: :json
    assert_response :not_found
    get api_conversation_messages_path(conversation), headers: auth_headers(user), as: :json
    assert_response :not_found

    sign_out :user
    get api_conversations_path, headers: auth_headers(create(:user, :admin)), as: :json
    assert_response :ok
  end

  test "opening the forum takes effect on the next request" do
    close_forum!
    get forum_root_path
    assert_response :not_found

    Site::Settings.instance.update!(forum_enabled: true)

    get forum_root_path
    assert_response :ok
  end

  test "while the forum is closed, the sitemaps leave it out" do
    close_forum!

    get sitemap_path(format: :xml)
    refute_includes response.body, "sitemap-forum"

    get sitemap_forum_path(format: :xml)
    assert_response :not_found
    get sitemap_forum_threads_path(1, format: :xml)
    assert_response :not_found
  end

  test "while the forum is closed, links go to the old forum" do
    close_forum!
    thread = create :forum_thread

    get community_path
    assert_includes response.body, %(href="https://forum.exercism.org")
    assert_includes response.body, %(href="https://forum.exercism.org/t/#{thread.slug}/#{thread.id}")
    assert_includes response.body, %(href="https://forum.exercism.org/c/exercism/4")
    refute_includes response.body, "/forum\""
  end

  test "once the forum opens, links go to it" do
    get community_path

    assert_includes response.body, %(href="http://test.exercism.org/forum")
    assert_includes response.body, %(href="/forum/building-exercism")
    refute_includes response.body, %(href="https://forum.exercism.org")
    refute_includes response.body, %(href="https://forum.exercism.org/c/exercism/4")
  end

  test "while the forum is closed, the header sends everyone but admins to the old forum" do
    close_forum!
    sign_in!

    get tracks_path
    assert_includes response.body, %(href="https://forum.exercism.org")

    sign_in!(create(:user, :admin))
    get tracks_path
    refute_includes response.body, %(href="https://forum.exercism.org")
  end

  test "while messages are closed, the user menu leaves them out for everyone but admins" do
    close_messages!
    sign_in!

    get tracks_path
    refute(menu_items.any? { |item| item["className"] == "opt messages" })

    sign_in!(create(:user, :admin))
    get tracks_path
    assert(menu_items.any? { |item| item["className"] == "opt messages" })
  end

  private
  def auth_headers(user)
    user.confirm
    { "Authorization" => "Bearer #{create(:user_auth_token, user:).token}" }
  end

  def menu_items
    node = Nokogiri::HTML(response.body).at_css("[data-react-id='dropdowns-dropdown']")
    JSON.parse(node["data-react-data"])["menu_items"]
  end
end
