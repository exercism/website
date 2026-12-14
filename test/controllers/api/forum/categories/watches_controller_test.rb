require_relative "../../base_test_case"

class API::Forum::Categories::WatchesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_category_watch_path, args: 1, method: :post
  guard_incorrect_token! :api_forum_category_watch_path, args: 1, method: :delete

  test "watches and unwatches a category" do
    setup_user
    category = Forum::Category.find(:programming)

    post api_forum_category_watch_path(category), headers: @headers, as: :json
    assert_response :ok
    assert_equal({ "is_watching" => true }, response.parsed_body)
    assert Forum::CategoryWatch.exists?(user: @current_user, category:)

    delete api_forum_category_watch_path(category), headers: @headers, as: :json
    assert_response :ok
    assert_equal({ "is_watching" => false }, response.parsed_body)
    refute Forum::CategoryWatch.exists?
  end

  test "the Moderators category is not found for anyone but moderators" do
    setup_user
    category = Forum::Category.find(:building_moderators)

    post api_forum_category_watch_path(category), headers: @headers, as: :json

    assert_response :not_found
    refute Forum::CategoryWatch.exists?
  end

  test "the Maintainer admins category is not found for a moderator" do
    setup_user(create(:user, roles: [:moderator]))

    post api_forum_category_watch_path(Forum::Category.find(:building_maintainer_admins)), headers: @headers, as: :json

    assert_response :not_found
  end

  test "a moderator can watch the Moderators category" do
    setup_user(create(:user, roles: [:moderator]))
    category = Forum::Category.find(:building_moderators)

    post api_forum_category_watch_path(category), headers: @headers, as: :json

    assert_response :ok
    assert Forum::CategoryWatch.exists?(user: @current_user, category:)
  end

  test "watches and unwatches only the list in the params" do
    setup_user
    track = create :track
    exercise = create(:practice_exercise, track:)
    programming = Forum::Category.find(:programming)
    create(:forum_category_watch, user: @current_user, category: programming)

    {
      { track_slug: track.slug } => { track_id: track.id },
      { track_slug: track.slug, exercise_slug: exercise.slug } => { track_id: track.id, exercise_id: exercise.id },
      { track_slug: "general" } => { general: true }
    }.each do |params, filter|
      post api_forum_category_watch_path(programming), params:, headers: @headers, as: :json
      assert_response :ok
      assert_equal [{}, filter], Forum::CategoryWatch.order(:id).map(&:filter)

      delete api_forum_category_watch_path(programming), params:, headers: @headers, as: :json
      assert_response :ok
      assert_equal [{}], Forum::CategoryWatch.all.map(&:filter)
    end
  end

  test "watches a language's list" do
    setup_user

    post api_forum_category_watch_path(Forum::Category.find(:support_translation)), params: { locale: "de" }, headers: @headers,
      as: :json

    assert_response :ok
    assert_equal({ locale: "de" }, Forum::CategoryWatch.sole.filter)
  end

  test "a list that doesn't exist, or that the user can't see, is not found" do
    setup_user
    track = create :track

    [
      [:programming, { track_slug: "unknown" }],
      [:programming, { track_slug: track.slug, exercise_slug: "unknown" }],
      [:off_topic, { track_slug: track.slug }],
      [:support_translation, { locale: "unknown" }],
      [:building, { track_slug: "moderators" }]
    ].each do |key, params|
      post api_forum_category_watch_path(Forum::Category.find(key)), params:, headers: @headers, as: :json
      assert_response :not_found
    end
    refute Forum::CategoryWatch.exists?
  end
end
