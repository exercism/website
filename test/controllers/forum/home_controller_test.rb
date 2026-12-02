require "test_helper"

class Forum::HomeControllerTest < ActionDispatch::IntegrationTest
  test "shows the latest threads to a signed-out visitor" do
    category = create :forum_category, name: "General"
    create(:forum_category, :staff_only)
    thread = create(:forum_thread, category:)
    create :forum_thread, category: create(:forum_category, :staff_only)
    thread.thread_tags.create!(tag: create(:forum_tag, name: "ruby"))

    get forum_root_path

    assert_response :ok
    assert_inertia_component "Forum/Home/Index"
    assert_inertia_props(viewer: nil, thread_states: {}, order: "latest", filter: nil)
    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
    assert_equal(["General"], inertia.props[:categories].map { |c| c[:name] })
    assert_equal(["ruby"], inertia.props[:tags].map { |t| t[:name] })
    assert_no_inertia_prop :new_thread
  end

  test "orders by top and pages" do
    Forum::Thread::Retrieve.expects(:call).with(order: :top, page: "2").returns(Forum::Thread.page(2))

    get forum_root_path(order: "top", page: 2)

    assert_inertia_props(order: "top")
  end

  test "has the signed-in user's markers" do
    thread = create :forum_thread
    3.times { create :forum_post, thread: }
    sign_in!
    create :forum_thread_reading, user: @current_user, thread:, last_read_post_number: 1

    get forum_root_path

    assert_inertia_props(viewer: { handle: @current_user.handle, is_onboarded: true })
    assert_equal(
      { "last_read_post_number" => 1, "unread_count" => 2, "is_new" => false },
      inertia.props[:thread_states][thread.id.to_s]
    )
  end

  test "lists unread threads" do
    thread = create :forum_thread
    3.times { create :forum_post, thread: }
    create :forum_thread
    sign_in!
    create :forum_thread_reading, user: @current_user, thread:, last_read_post_number: 1

    get forum_root_path(filter: "unread")

    assert_inertia_props(filter: "unread")
    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "leaves out deleted threads" do
    thread = create :forum_thread
    create :forum_thread, deleted_at: Time.current

    get forum_root_path

    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "lists new threads" do
    thread = create :forum_thread
    sign_in!

    get forum_root_path(filter: "new")

    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "the personal lists need a signed-in user" do
    get forum_root_path(filter: "unread")

    assert_redirected_to new_user_session_path
  end

  test "an Inertia visit to a personal list loads the sign-in page in full, and comes back" do
    get forum_root_path(filter: "unread"), headers: inertia_headers

    assert_response :conflict
    assert_equal new_user_session_path, response.headers["X-Inertia-Location"]
    assert_equal "/forum?filter=unread", session["user_return_to"]
  end

  test "ignores an unknown filter" do
    get forum_root_path(filter: "liked")

    assert_response :ok
    assert_inertia_props(filter: nil)
  end

  test "can be read by a user who hasn't onboarded" do
    sign_in! create(:user, :not_onboarded)

    get forum_root_path

    assert_response :ok
    assert_inertia_props(viewer: { handle: @current_user.handle, is_onboarded: false })
  end

  test "lists the staff-only categories for staff" do
    create :forum_category, :staff_only, name: "Moderation"
    sign_in! create(:user, roles: [:maintainer_admin])

    get forum_root_path

    assert_equal(["Moderation"], inertia.props[:categories].map { |c| c[:name] })
  end

  test "loads what a new thread needs when the modal asks for it" do
    category = create :forum_category
    sign_in!
    create :forum_draft, user: @current_user, title: "Half a title"

    get forum_root_path
    inertia_reload_only :new_thread

    new_thread = inertia.props[:new_thread]
    assert_equal([category.id], new_thread[:categories].map { |c| c[:id] })
    assert_equal [], new_thread[:tag_suggestions]
    assert_equal "Half a title", new_thread[:draft][:title]
  end

  test "only suggests tags that are in use, most used first" do
    create :forum_tag, name: "ruby", threads_count: 2
    create :forum_tag, name: "go", threads_count: 5
    create :forum_tag, name: "unused"
    create :forum_category, :staff_only
    create :forum_draft
    sign_in!

    get forum_root_path
    inertia_reload_only :new_thread

    assert_equal({ "categories" => [], "tag_suggestions" => %w[go ruby], "draft" => nil }, inertia.props[:new_thread])
  end

  test "retrieves the threads once for a page, and not for a visit that doesn't ask for them" do
    sign_in!
    Forum::Thread::Retrieve.expects(:call).once.returns(Forum::Thread.page(1))

    get forum_root_path
    inertia_reload_only :new_thread
  end

  test "a page of the list keeps its order and filter" do
    sign_in!

    get forum_root_path(filter: "new", page: 2)
    inertia_reload_only :threads, :thread_states, :order, :filter

    assert_inertia_props(order: "latest", filter: "new")
    assert_equal 2, inertia.props[:threads][:meta][:current_page]

    get forum_root_path(order: "top", page: 2)
    inertia_reload_only :threads, :thread_states, :order, :filter

    assert_inertia_props(order: "top", filter: nil)
  end

  test "an Inertia response is never public" do
    Forum::HomeController.any_instance.expects(:cache_public_action!).never

    get forum_root_path, headers: inertia_headers

    assert_equal "private, no-store", response.headers["Cache-Control"]
  end

  test "a page load can be cached" do
    Forum::HomeController.any_instance.expects(:cache_public_action!).with(edge_ttl: 10.minutes)

    get forum_root_path

    assert_response :ok
  end

  private
  def inertia_headers = { "X-Inertia" => "true", "X-Requested-With" => "XMLHttpRequest" }
end
