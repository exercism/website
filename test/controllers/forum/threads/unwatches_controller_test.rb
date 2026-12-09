require "test_helper"

class Forum::Threads::UnwatchesControllerTest < ActionDispatch::IntegrationTest
  test "shows the page without signing in, and changes nothing" do
    watch = create :forum_thread_watch
    thread = watch.thread
    token = Forum::UnwatchToken.generate(watch.user, thread, nil)

    get forum_thread_unwatch_path(thread.slug, thread, token:)

    assert_response :ok
    assert_inertia_component "Forum/Threads/Unwatches/Show"
    unwatch = inertia.props[:unwatch]
    assert_equal token, unwatch[:token]
    assert_equal({ "id" => thread.id, "slug" => thread.slug, "title" => thread.title }, unwatch[:thread])
    assert_nil unwatch[:category]
    assert unwatch[:isEmailedAboutThread]
    assert unwatch[:isWatchingThread]
    refute unwatch[:isWatchingCategory]
    assert_equal "Stop emails about this thread", inertia.props[:copy][:stopThreadEmails]
    assert_includes inertia.props[:preferencesUrl], "/unsubscribe"
    assert watch.reload.watching?
  end

  test "offers the category for an email from a watched category" do
    thread = create :forum_thread
    category_watch = create(:forum_category_watch, category: thread.category)
    token = Forum::UnwatchToken.generate(category_watch.user, thread, thread.category)

    get forum_thread_unwatch_path(thread.slug, thread, token:)

    unwatch = inertia.props[:unwatch]
    assert_equal({ "id" => thread.category.key, "name" => thread.category.name }, unwatch[:category])
    assert unwatch[:isEmailedAboutThread]
    refute unwatch[:isWatchingThread]
    assert unwatch[:isWatchingCategory]
    assert_equal "Stop watching Off-topic", inertia.props[:copy][:stopWatchingCategory]
    assert_equal "We email you about this thread because you watch Off-topic.",
      inertia.props[:copy][:watchingThroughCategory]
  end

  test "a bad token, or one for another thread, shows that the link isn't valid" do
    watch = create :forum_thread_watch
    thread = watch.thread
    token = Forum::UnwatchToken.generate(watch.user, thread, nil)
    other = create :forum_thread

    get forum_thread_unwatch_path(thread.slug, thread, token: "#{token}x")
    assert_response :ok
    assert_inertia_props(unwatch: nil)

    get forum_thread_unwatch_path(other.slug, other, token:)
    assert_inertia_props(unwatch: nil)
  end
end
