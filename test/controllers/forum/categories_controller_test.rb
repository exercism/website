require "test_helper"

class Forum::CategoriesControllerTest < ActionDispatch::IntegrationTest
  test "shows a category with its subcategories' threads" do
    category = create :forum_category, slug: "programming"
    child = create :forum_category, slug: "ruby", parent: category
    thread = create :forum_thread, category: child
    create :forum_thread

    get forum_category_path("programming")

    assert_response :ok
    assert_inertia_component "Forum/Categories/Show"
    assert_inertia_props(parent: nil)
    assert_equal "programming", inertia.props[:category][:path]
    assert_equal(["programming/ruby"], inertia.props[:category][:subcategories].map { |c| c[:path] })
    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "shows a subcategory with its parent" do
    category = create :forum_category, slug: "programming"
    create :forum_category, slug: "ruby", parent: category

    get forum_subcategory_path("programming", "ruby")

    assert_equal "programming/ruby", inertia.props[:category][:path]
    assert_equal category.id, inertia.props[:parent][:id]
  end

  test "404s for an unknown category" do
    get forum_category_path("nope")

    assert_response :not_found
  end

  test "a staff-only category is a 404 for everyone but staff, and never cached" do
    Forum::CategoriesController.any_instance.expects(:cache_public_action!).never
    create :forum_category, :staff_only, slug: "staff"

    get forum_category_path("staff")
    assert_response :not_found

    sign_in!
    get forum_category_path("staff")
    assert_response :not_found
  end

  test "staff can see a staff-only category" do
    category = create :forum_category, :staff_only, slug: "staff"
    thread = create(:forum_thread, category:)
    sign_in! create(:user, roles: [:maintainer_admin])

    get forum_category_path("staff")

    assert_response :ok
    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
    refute_includes response.headers["Cache-Control"].to_s, "public"
  end

  test "retrieves the threads once for a page, and not for a visit that doesn't ask for them" do
    create :forum_category, slug: "general"
    sign_in!
    Forum::Thread::Retrieve.expects(:call).once.returns(Forum::Thread.page(1))

    get forum_category_path("general")
    inertia_reload_only :new_thread
  end
end
