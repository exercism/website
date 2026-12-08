require_relative "../base_test_case"

class API::Forum::TracksControllerTest < API::BaseTestCase
  test "lists the active tracks by title for a signed-out request" do
    ruby = create :track, :random_slug, title: "Ruby"
    elixir = create :track, :random_slug, title: "Elixir"
    create :track, :random_slug, title: "Abandoned", active: false

    get api_forum_tracks_path, as: :json

    assert_response :ok
    assert_equal [
      { "slug" => elixir.slug, "title" => "Elixir", "icon_url" => elixir.icon_url },
      { "slug" => ruby.slug, "title" => "Ruby", "icon_url" => ruby.icon_url }
    ], response.parsed_body["tracks"]
  end

  test "works for a user who hasn't onboarded" do
    setup_user(create(:user, :not_onboarded))
    create :track, :random_slug

    get api_forum_tracks_path, headers: @headers, as: :json

    assert_response :ok
  end

  test "lets Cloudflare and browsers keep the list for ten minutes" do
    get api_forum_tracks_path, as: :json

    cache_control = response.headers["Cache-Control"].split(/,\s*/)
    assert_includes cache_control, "public"
    assert_includes cache_control, "max-age=600"
    assert_includes cache_control, "s-maxage=600"
  end
end
