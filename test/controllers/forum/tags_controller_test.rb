require "test_helper"

class Forum::TagsControllerTest < ActionDispatch::IntegrationTest
  test "shows the threads with a tag" do
    thread = create :forum_thread
    thread.thread_tags.create!(tag: create(:forum_tag, name: "c++"))
    create :forum_thread

    get forum_tag_path("c++")

    assert_response :ok
    assert_inertia_component "Forum/Tags/Show"
    assert_inertia_props(tag: "c++")
    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "finds a tag with a dot in its name" do
    create :forum_tag, name: "node.js"

    get forum_tag_path("node.js")

    assert_response :ok
  end

  test "404s for an unknown tag" do
    get forum_tag_path("nope")

    assert_response :not_found
  end

  test "retrieves the threads once for a page, and not for a visit that doesn't ask for them" do
    create :forum_tag, name: "ruby"
    sign_in!
    Forum::Thread::Retrieve.expects(:call).once.returns(Forum::Thread.page(1))

    get forum_tag_path("ruby")
    inertia_reload_only :new_thread
  end
end
