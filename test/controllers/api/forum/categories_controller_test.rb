require_relative "../base_test_case"

class API::Forum::CategoriesControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_categories_path

  test "index gives the public categories as a tree to normal users" do
    setup_user
    parent = create :forum_category, position: 1
    child = create(:forum_category, parent:)
    create :forum_category, :staff_only, position: 2

    get api_forum_categories_path, headers: @headers, as: :json

    assert_response :ok
    assert_equal([parent.id], response.parsed_body["categories"].map { |c| c["id"] })
    assert_equal([child.id], response.parsed_body.dig("categories", 0, "subcategories").map { |c| c["id"] })
  end

  test "index gives moderators the staff-only categories too" do
    setup_user create(:user, roles: [:moderator])
    public = create :forum_category, position: 1
    staff = create :forum_category, :staff_only, position: 2
    staff_child = create(:forum_category, parent: staff)

    get api_forum_categories_path, headers: @headers, as: :json

    assert_equal([public.id, staff.id], response.parsed_body["categories"].map { |c| c["id"] })
    assert_equal([staff_child.id], response.parsed_body.dig("categories", 1, "subcategories").map { |c| c["id"] })
    assert response.parsed_body.dig("categories", 1, "is_staff_only")
  end

  test "index needs no onboarding" do
    setup_user(create(:user, :not_onboarded))

    get api_forum_categories_path, headers: @headers, as: :json

    assert_response :ok
  end
end
