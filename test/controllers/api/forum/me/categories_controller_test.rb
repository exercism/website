require_relative "../../base_test_case"

class API::Forum::Me::CategoriesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_me_categories_path

  test "lists only public categories for everyone else" do
    setup_user
    create :forum_category, slug: "general"
    create :forum_category, :staff_only, slug: "staff"

    get api_forum_me_categories_path, headers: @headers, as: :json

    assert_response :ok
    assert_equal "private, no-store", response.headers["Cache-Control"]
    assert_equal(["general"], response.parsed_body["categories"].map { |c| c["slug"] })
  end

  test "includes staff-only categories for staff" do
    setup_user(create(:user, :maintainer_admin))
    create :forum_category, slug: "general"
    staff = create :forum_category, :staff_only, slug: "staff"
    create :forum_category, slug: "private-notes", parent: staff

    get api_forum_me_categories_path, headers: @headers, as: :json

    categories = response.parsed_body["categories"]
    assert_equal(%w[general staff], categories.map { |c| c["slug"] })
    assert_equal(["private-notes"], categories.last["subcategories"].map { |c| c["slug"] })
    assert categories.last["is_staff_only"]
  end
end
