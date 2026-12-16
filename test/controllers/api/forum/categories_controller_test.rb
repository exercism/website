require_relative "../base_test_case"

class API::Forum::CategoriesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_categories_path

  test "index gives the public categories as a tree to normal users" do
    setup_user

    get api_forum_categories_path, headers: @headers, as: :json

    assert_response :ok
    categories = response.parsed_body["categories"]
    assert_equal(%w[announcements programming support building off_topic], categories.map { |c| c["id"] })
    assert_equal(%w[support_questions support_translation support_accessibility support_content support_account support_other],
      categories.find { |c| c["id"] == "support" }["subcategories"].map { |c| c["id"] })
    building = categories.find { |c| c["id"] == "building" }
    assert_equal(%w[building_forum building_snippets building_representations], building["subcategories"].map { |c| c["id"] })
  end

  test "index says which categories have a track filter" do
    setup_user

    get api_forum_categories_path, headers: @headers, as: :json

    building = response.parsed_body["categories"].find { |c| c["id"] == "building" }
    assert building["is_track_specific"]
    refute building["subcategories"].find { |c| c["id"] == "building_forum" }["is_track_specific"]
  end

  test "index gives moderators the Moderators category and the Bootcamp category too" do
    setup_user create(:user, roles: [:moderator])

    get api_forum_categories_path, headers: @headers, as: :json

    categories = response.parsed_body["categories"]
    assert_equal(%w[announcements programming support building off_topic bootcamp], categories.map { |c| c["id"] })
    building = categories.find { |c| c["id"] == "building" }
    assert_equal(%w[building_forum building_snippets building_representations
                    building_moderators], building["subcategories"].map { |c| c["id"] })
    assert_equal "moderators", building.dig("subcategories", 3, "audience")
    assert_equal([false, true, true, true], building["subcategories"].map { |c| c["is_track_specific"] })
  end

  test "index gives maintainer admins the Maintainer admins category" do
    setup_user create(:user, roles: [:maintainer_admin])

    get api_forum_categories_path, headers: @headers, as: :json

    building = response.parsed_body["categories"].find { |c| c["id"] == "building" }
    assert_equal(%w[building_forum building_snippets building_representations
                    building_maintainer_admins], building["subcategories"].map { |c| c["id"] })
  end

  test "index needs no onboarding" do
    setup_user(create(:user, :not_onboarded))

    get api_forum_categories_path, headers: @headers, as: :json

    assert_response :ok
  end
end
