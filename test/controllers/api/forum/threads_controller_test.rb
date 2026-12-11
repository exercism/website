require_relative "../base_test_case"

class API::Forum::ThreadsControllerTest < API::BaseTestCase
  guard_incorrect_token! :api_forum_threads_path, method: :post
  guard_incorrect_token! :api_forum_thread_path, args: 1, method: :delete
  guard_incorrect_token! :api_forum_thread_path, args: 1, method: :patch

  test "create makes a thread and returns it" do
    setup_user
    category = Forum::Category.find(:programming)

    post api_forum_threads_path, params: {
      category_id: category.id, title: "My new thread", content_markdown: "Hello"
    }, headers: @headers, as: :json

    assert_response :created
    thread = Forum::Thread.last
    assert_equal({ "thread" => JSON.parse(Forum::SerializeThread.(thread).to_json) }, response.parsed_body)
    assert_equal "/forum/t/#{thread.slug}/#{thread.id}", response.parsed_body.dig("thread", "links", "self")
    assert_equal @current_user, thread.user
    assert_equal "<p>Hello</p>\n", thread.first_post.content_html
  end

  test "create sends validation errors for each field" do
    setup_user

    post api_forum_threads_path, params: {
      category_id: "programming", title: "Hi", content_markdown: "x"
    }, headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "failed_validations", response.parsed_body.dig("error", "type")
    assert_includes response.parsed_body.dig("error", "errors", "title").first, "too short"
    assert_equal 0, Forum::Thread.count
  end

  test "create sends each validation error as a whole sentence in the request's locale" do
    setup_user

    post api_forum_threads_path, params: {
      category_id: "programming", title: "Hello world", content_markdown: ""
    }, headers: @headers, as: :json

    assert_response :bad_request
    assert_includes response.parsed_body.dig("error", "full_messages"), "Your post can't be blank"
  end

  test "create sends a validation error for the content" do
    setup_user

    post api_forum_threads_path, params: {
      category_id: "programming", title: "A fine title", content_markdown: ""
    }, headers: @headers, as: :json

    assert_response :bad_request
    assert response.parsed_body.dig("error", "errors", "content_markdown").present?
    assert_equal 0, Forum::Thread.count
  end

  test "create will not post into the moderators' category for other users" do
    setup_user

    post api_forum_threads_path, params: {
      category_id: "building_moderators", title: "Sneaky thread", content_markdown: "x"
    }, headers: @headers, as: :json

    assert_response :not_found
    assert_equal "forum_category_not_found", response.parsed_body.dig("error", "type")
    assert_equal 0, Forum::Thread.count
  end

  test "create lets moderators post into the moderators' category" do
    setup_user create(:user, roles: [:moderator])

    post api_forum_threads_path, params: {
      category_id: "building_moderators", title: "Moderators thread", content_markdown: "x"
    }, headers: @headers, as: :json

    assert_response :created
  end

  test "create needs a category" do
    setup_user

    post api_forum_threads_path, params: { title: "No category here", content_markdown: "x" }, headers: @headers, as: :json

    assert_response :not_found
    assert_equal 0, Forum::Thread.count
  end

  test "create needs an onboarded user" do
    setup_user(create(:user, :not_onboarded))

    post api_forum_threads_path, params: {
      category_id: "programming", title: "My new thread", content_markdown: "x"
    }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "not_onboarded", response.parsed_body.dig("error", "type")
    assert_equal 0, Forum::Thread.count
  end

  test "create has no thread limit for moderators" do
    setup_user create(:user, roles: [:moderator])
    Rails.cache.write("rate-limit:forum_threads:#{@current_user.id}", 5)

    post api_forum_threads_path, params: {
      category_id: "programming", title: "Moderators are exempt", content_markdown: "x"
    }, headers: @headers, as: :json

    assert_response :created
  end

  test "create is limited to 5 threads in 10 minutes" do
    setup_user
    Rails.cache.write("rate-limit:forum_threads:#{@current_user.id}", 5)

    post api_forum_threads_path, params: {
      category_id: "programming", title: "One too many", content_markdown: "x"
    }, headers: @headers, as: :json

    assert_response :too_many_requests
    assert_equal 0, Forum::Thread.count
  end

  test "create sets the track and exercise from their slugs" do
    setup_user
    exercise = create :practice_exercise

    post api_forum_threads_path, params: {
      category_id: "programming", title: "A thread about Bob", content_markdown: "Hello",
      track_slug: exercise.track.slug, exercise_slug: exercise.slug
    }, headers: @headers, as: :json

    assert_response :created
    thread = Forum::Thread.last
    assert_equal exercise.track, thread.track
    assert_equal exercise, thread.exercise
    assert_equal %w[ruby Ruby], response.parsed_body.dig("thread", "track").values_at("slug", "title")
    assert_equal %w[bob Bob], response.parsed_body.dig("thread", "exercise").values_at("slug", "title")
  end

  test "create refuses an unknown track or exercise" do
    setup_user
    category = Forum::Category.find(:programming)

    post api_forum_threads_path, params: {
      category_id: category.id, title: "A thread about Bob", content_markdown: "Hello", track_slug: "nope"
    }, headers: @headers, as: :json
    assert_response :not_found
    assert_equal "track_not_found", response.parsed_body.dig("error", "type")

    post api_forum_threads_path, params: {
      category_id: category.id, title: "A thread about Bob", content_markdown: "Hello",
      track_slug: create(:track, :random_slug, active: false).slug
    }, headers: @headers, as: :json
    assert_response :not_found
    assert_equal "track_not_found", response.parsed_body.dig("error", "type")

    post api_forum_threads_path, params: {
      category_id: category.id, title: "A thread about Bob", content_markdown: "Hello",
      track_slug: create(:track, :random_slug).slug, exercise_slug: "nope"
    }, headers: @headers, as: :json
    assert_response :not_found
    assert_equal "exercise_not_found", response.parsed_body.dig("error", "type")
    assert_equal 0, Forum::Thread.count
  end

  test "create sets a Translation thread's language, and refuses an unknown one" do
    setup_user

    post api_forum_threads_path, params: {
      category_id: "support_translation", title: "Glossary for pt-BR", content_markdown: "Hello", locale: "pt-BR"
    }, headers: @headers, as: :json

    assert_response :created
    assert_equal "pt-BR", Forum::Thread.last.locale
    assert_equal "pt-BR", response.parsed_body.dig("thread", "locale")

    %w[xx en].each do |locale|
      post api_forum_threads_path, params: {
        category_id: "support_translation", title: "Glossary for #{locale}", content_markdown: "Hello", locale:
      }, headers: @headers, as: :json
      assert_response :bad_request
      assert_equal "forum_invalid_locale", response.parsed_body.dig("error", "type")
    end
    assert_equal 1, Forum::Thread.count
  end

  test "create keeps a track outside Exercises & Content and drops a language outside Translation" do
    setup_user
    track = create(:track, :random_slug)

    post api_forum_threads_path, params: {
      category_id: "support_questions", title: "A question about Ruby", content_markdown: "Hello",
      track_slug: track.slug, locale: "de"
    }, headers: @headers, as: :json

    assert_response :created
    assert_equal [track, nil], [Forum::Thread.last.track, Forum::Thread.last.locale]
  end

  test "create keeps moderators-only categories for moderators" do
    category = Forum::Category.find(:announcements)
    params = { category_id: category.id, title: "Announcing something", content_markdown: "Hello" }

    setup_user
    post api_forum_threads_path, params:, headers: @headers, as: :json
    assert_response :forbidden
    assert_equal "forum_category_moderators_only", response.parsed_body.dig("error", "type")
    assert_equal 0, Forum::Thread.count
  end

  test "create lets moderators start threads in a moderators-only category" do
    setup_user create(:user, roles: [:moderator])

    post api_forum_threads_path, params: {
      category_id: "announcements", title: "Announcing something", content_markdown: "Hello"
    }, headers: @headers, as: :json

    assert_response :created
  end

  test "create makes the author watch the thread" do
    setup_user

    post api_forum_threads_path, params: {
      category_id: "programming", title: "My new thread", content_markdown: "Hello"
    }, headers: @headers, as: :json

    assert_response :created
    assert Forum::ThreadWatch.find_by!(user: @current_user).watching?
  end

  test "a moderator can change a thread's category, track and exercise" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    category = Forum::Category.find(:programming)
    exercise = create :practice_exercise

    patch api_forum_thread_path(thread), params: {
      category_id: category.id, track_slug: exercise.track.slug, exercise_slug: exercise.slug
    }, headers: @headers, as: :json

    assert_response :ok
    assert_equal [category, exercise.track, exercise], [thread.reload.category, thread.track, thread.exercise]
    assert_equal category.id, response.parsed_body.dig("thread", "category", "id")
    assert_equal "bob", response.parsed_body.dig("thread", "exercise", "slug")
  end

  test "a moderator can clear the track, and keys that aren't sent stay" do
    setup_user create(:user, roles: [:moderator])
    exercise = create :practice_exercise
    thread = create :forum_thread, track: exercise.track, exercise: exercise
    category = thread.category

    patch api_forum_thread_path(thread), params: { exercise_slug: nil }, headers: @headers, as: :json
    assert_response :ok
    assert_equal [category, exercise.track, nil], [thread.reload.category, thread.track, thread.exercise]

    patch api_forum_thread_path(thread), params: { track_slug: nil }, headers: @headers, as: :json
    assert_response :ok
    assert_equal [category, nil, nil], [thread.reload.category, thread.track, thread.exercise]
  end

  test "a moderator can set and clear a Translation thread's language" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread, category: Forum::Category.find(:support_translation)

    patch api_forum_thread_path(thread), params: { locale: "de" }, headers: @headers, as: :json
    assert_response :ok
    assert_equal "de", thread.reload.locale
    assert_equal "de", response.parsed_body.dig("thread", "locale")

    patch api_forum_thread_path(thread), params: { locale: "nope" }, headers: @headers, as: :json
    assert_response :bad_request
    assert_equal "forum_invalid_locale", response.parsed_body.dig("error", "type")

    patch api_forum_thread_path(thread), params: { locale: nil }, headers: @headers, as: :json
    assert_response :ok
    assert_nil thread.reload.locale
  end

  test "moving a thread out of Translation clears its language" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread, category: Forum::Category.find(:support_translation), locale: "de"

    patch api_forum_thread_path(thread), params: { category_id: "support_other" }, headers: @headers, as: :json

    assert_response :ok
    assert_nil thread.reload.locale
  end

  test "update locks and unlocks a thread" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread

    patch api_forum_thread_path(thread), params: { locked: true }, headers: @headers, as: :json

    assert_response :ok
    assert thread.reload.locked?
    assert response.parsed_body.dig("thread", "is_locked")
    locked_at = thread.locked_at

    patch api_forum_thread_path(thread), params: { locked: true }, headers: @headers, as: :json
    assert_equal locked_at, thread.reload.locked_at

    patch api_forum_thread_path(thread), params: { locked: false }, headers: @headers, as: :json

    assert_response :ok
    refute thread.reload.locked?
    refute response.parsed_body.dig("thread", "is_locked")
  end

  test "update pins and unpins a thread, and keeps the other keys" do
    setup_user create(:user, roles: [:moderator])
    category = Forum::Category.find(:programming)
    thread = create(:forum_thread, category:)

    patch api_forum_thread_path(thread), params: { pinned: true }, headers: @headers, as: :json

    assert_response :ok
    assert thread.reload.pinned?
    assert response.parsed_body.dig("thread", "is_pinned")
    refute thread.locked?
    assert_equal category, thread.category

    patch api_forum_thread_path(thread), params: { pinned: false, locked: true }, headers: @headers, as: :json

    refute thread.reload.pinned?
    assert thread.locked?
  end

  test "a moderator can still reply in a thread that is locked" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    patch api_forum_thread_path(thread), params: { locked: true }, headers: @headers, as: :json

    post api_forum_thread_posts_path(thread), params: { content_markdown: "Still here" }, headers: @headers, as: :json

    assert_response :created
  end

  test "update refuses locked and pinned that are not true or false" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread

    patch api_forum_thread_path(thread), params: { locked: "maybe" }, headers: @headers, as: :json

    assert_response :bad_request
    assert_equal "forum_invalid_flag", response.parsed_body.dig("error", "type")
    assert_equal "locked and pinned must be true or false.", response.parsed_body.dig("error", "message")

    patch api_forum_thread_path(thread), params: { pinned: nil }, headers: @headers, as: :json

    assert_response :bad_request
    refute thread.reload.pinned?
  end

  test "update refuses locking and pinning to normal users" do
    setup_user
    thread = create :forum_thread, user: @current_user

    patch api_forum_thread_path(thread), params: { locked: true, pinned: true }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_moderator_required", response.parsed_body.dig("error", "type")
    refute thread.reload.locked?
    refute thread.pinned?
  end

  test "update refuses an unknown category, track or exercise" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread

    patch api_forum_thread_path(thread), params: { category_id: "nope" }, headers: @headers, as: :json
    assert_response :not_found
    assert_equal "forum_category_not_found", response.parsed_body.dig("error", "type")

    patch api_forum_thread_path(thread), params: { track_slug: "nope" }, headers: @headers, as: :json
    assert_equal "track_not_found", response.parsed_body.dig("error", "type")

    patch api_forum_thread_path(thread), params: { exercise_slug: "bob" }, headers: @headers, as: :json
    assert_equal "exercise_not_found", response.parsed_body.dig("error", "type")
  end

  test "update is for moderators only" do
    setup_user
    thread = create :forum_thread, user: @current_user
    category = Forum::Category.find(:programming)

    patch api_forum_thread_path(thread), params: { category_id: category.id }, headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_moderator_required", response.parsed_body.dig("error", "type")
    refute_equal category, thread.reload.category
  end

  test "the author can delete their thread while it has no replies" do
    setup_user
    thread = create :forum_thread, user: @current_user
    create(:forum_post, thread:, user: @current_user)

    delete api_forum_thread_path(thread), headers: @headers, as: :json

    assert_response :ok
    refute Forum::Thread.exists?(thread.id)
    assert_equal thread.category.path_slug, response.parsed_body.dig("thread", "category", "path")
  end

  test "the author can delete their thread with their own replies" do
    setup_user
    thread = create :forum_thread, user: @current_user
    create(:forum_post, thread:, user: @current_user)
    create(:forum_post, thread:, user: @current_user)

    delete api_forum_thread_path(thread), headers: @headers, as: :json

    assert_response :ok
    refute Forum::Thread.exists?(thread.id)
  end

  test "the author can't delete a thread once someone else has replied" do
    setup_user
    thread = create :forum_thread, user: @current_user
    create(:forum_post, thread:, user: @current_user)
    create(:forum_post, thread:)

    delete api_forum_thread_path(thread), headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_thread_has_replies", response.parsed_body.dig("error", "type")
    assert Forum::Thread.exists?(thread.id)
  end

  test "other users can't delete a thread" do
    setup_user
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)

    delete api_forum_thread_path(thread), headers: @headers, as: :json

    assert_response :forbidden
    assert_equal "forum_thread_not_deletable", response.parsed_body.dig("error", "type")
    assert Forum::Thread.exists?(thread.id)
  end

  test "moderators can delete someone else's thread, with its replies" do
    setup_user create(:user, roles: [:moderator])
    thread = create :forum_thread
    create(:forum_post, thread:, user: thread.user)
    create(:forum_post, thread:)

    delete api_forum_thread_path(thread), headers: @headers, as: :json

    assert_response :ok
    refute Forum::Thread.exists?(thread.id)
    assert_equal 0, Forum::Post.count
  end

  test "delete 404s for a thread in the moderators' category" do
    setup_user
    thread = create :forum_thread, user: @current_user, category: Forum::Category.find(:building_moderators)

    delete api_forum_thread_path(thread), headers: @headers, as: :json

    assert_response :not_found
    assert Forum::Thread.exists?(thread.id)
  end

  test "delete is limited to 10 a minute" do
    setup_user
    thread = create :forum_thread, user: @current_user
    Rails.cache.write("rate-limit:forum_deletes:#{@current_user.id}", 10)

    delete api_forum_thread_path(thread), headers: @headers, as: :json

    assert_response :too_many_requests
    assert Forum::Thread.exists?(thread.id)
  end

  guard_incorrect_token! :api_forum_thread_path, args: 1

  test "show gives the thread and a page of its posts in the feed shape" do
    setup_user
    thread = create :forum_thread
    first = create(:forum_post, thread:)
    second = create :forum_post, thread:, reply_to_post: first

    get api_forum_thread_path(thread), headers: @headers, as: :json

    assert_response :ok
    assert_equal JSON.parse(Forum::SerializeThread.(thread).to_json), response.parsed_body["thread"]
    assert_equal([first.id, second.id], response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal thread.id, response.parsed_body["posts"].first.dig("thread", "id")
    assert_equal 1, response.parsed_body["posts"].last["reply_to_post_number"]
    assert_equal({ "current_page" => 1, "total_count" => 2, "total_pages" => 1 }, response.parsed_body["meta"])
  end

  test "show pages through the posts" do
    setup_user
    thread = create :forum_thread
    posts = Array.new(3) { create :forum_post, thread: }

    get api_forum_thread_path(thread, per_page: 2, page: 2), headers: @headers, as: :json

    assert_equal([posts.last.id], response.parsed_body["posts"].map { |p| p["id"] })
    assert_equal 2, response.parsed_body.dig("meta", "total_pages")
  end

  test "show is a 404 for a thread normal users can't see" do
    setup_user
    staff = create :forum_thread, category: Forum::Category.find(:building_moderators)

    get api_forum_thread_path(staff), headers: @headers, as: :json

    assert_response :not_found
    assert_equal "forum_thread_not_found", response.parsed_body.dig("error", "type")
  end

  test "show gives moderators threads in the moderators' category" do
    setup_user create(:user, roles: [:moderator])
    staff = create :forum_thread, category: Forum::Category.find(:building_moderators)
    create :forum_post, thread: staff

    get api_forum_thread_path(staff), headers: @headers, as: :json
    assert_response :ok
  end

  test "show needs no onboarding" do
    setup_user(create(:user, :not_onboarded))

    get api_forum_thread_path(create(:forum_thread)), headers: @headers, as: :json

    assert_response :ok
  end

  test "create posts into the bootcamp category for bootcamp members only" do
    category = Forum::Category.find(:bootcamp)
    setup_user

    post api_forum_threads_path, params: {
      category_id: category.id, title: "Bootcamp thread", content_markdown: "x"
    }, headers: @headers, as: :json
    assert_response :not_found

    @current_user.data.update!(bootcamp_attendee: true)
    post api_forum_threads_path, params: {
      category_id: category.id, title: "Bootcamp thread", content_markdown: "x"
    }, headers: @headers, as: :json
    assert_response :created
  end

  test "show is a 404 for a bootcamp thread to people outside the bootcamp" do
    setup_user
    thread = create :forum_thread, category: Forum::Category.find(:bootcamp)

    get api_forum_thread_path(thread), headers: @headers, as: :json
    assert_response :not_found

    @current_user.data.update!(bootcamp_mentor: true)
    get api_forum_thread_path(thread), headers: @headers, as: :json
    assert_response :ok
  end

  test "index lists every thread the user can see, latest activity first, in the shape of thread show" do
    setup_user
    older = create :forum_thread, last_posted_at: 2.days.ago
    newer = create :forum_thread, last_posted_at: 1.hour.ago
    [older, newer].each { |thread| create :forum_post, thread: }
    create :forum_thread, category: Forum::Category.find(:building_moderators)

    get api_forum_threads_path, headers: @headers, as: :json

    assert_response :ok
    assert_equal [newer.id, older.id], response.parsed_body["threads"].pluck("id")
    assert_equal JSON.parse(Forum::SerializeThread.(newer).to_json), response.parsed_body["threads"].first
    assert_equal({ "current_page" => 1, "total_count" => 2, "total_pages" => 1 }, response.parsed_body["meta"])
  end

  test "index lists a category by its key or its path, with its subcategories" do
    setup_user
    translation = create :forum_thread, category: Forum::Category.find(:support_translation)
    support = create :forum_thread, category: Forum::Category.find(:support)
    create :forum_thread

    get api_forum_threads_path(category: "support_translation"), headers: @headers, as: :json
    assert_equal [translation.id], response.parsed_body["threads"].pluck("id")

    get api_forum_threads_path(category: "support/translation"), headers: @headers, as: :json
    assert_equal [translation.id], response.parsed_body["threads"].pluck("id")

    get api_forum_threads_path(category: "support", order: "oldest"), headers: @headers, as: :json
    assert_equal [translation.id, support.id], response.parsed_body["threads"].pluck("id")
  end

  test "index lists one Translation language, and refuses an unknown one" do
    setup_user
    translation = Forum::Category.find(:support_translation)
    pt_br = create :forum_thread, category: translation, locale: "pt-BR"
    create :forum_thread, category: translation, locale: "de"

    # Route helpers treat locale as the URL's locale prefix, so the query is written out.
    get "#{api_forum_threads_path}?category=support/translation&locale=pt-BR", headers: @headers, as: :json
    assert_equal [pt_br.id], response.parsed_body["threads"].pluck("id")
    assert_equal "pt-BR", response.parsed_body["threads"].first["locale"]

    get "#{api_forum_threads_path}?locale=xx", headers: @headers, as: :json
    assert_response :bad_request
    assert_equal "forum_invalid_locale", response.parsed_body.dig("error", "type")
  end

  test "index sorts oldest first and pages" do
    setup_user
    threads = [3, 2, 1].map { |days| create :forum_thread, last_posted_at: days.days.ago }

    get api_forum_threads_path(order: "oldest", per_page: 2, page: 2), headers: @headers, as: :json

    assert_equal [threads.last.id], response.parsed_body["threads"].pluck("id")
    assert_equal 2, response.parsed_body.dig("meta", "total_pages")
  end

  test "index is a 404 for a category that doesn't exist or the user can't see" do
    setup_user

    get api_forum_threads_path(category: "nope"), headers: @headers, as: :json
    assert_response :not_found
    assert_equal "forum_category_not_found", response.parsed_body.dig("error", "type")

    get api_forum_threads_path(category: "building_moderators"), headers: @headers, as: :json
    assert_response :not_found
  end

  test "index needs a signed-in user" do
    get api_forum_threads_path, as: :json

    assert_response :unauthorized
  end

  test "the system user sees every area and can look after threads" do
    setup_user create(:user, :system)
    areas = %i[building_maintainer_admins building_moderators bootcamp].map do |key|
      create(:forum_thread, category: Forum::Category.find(key)).tap { |thread| create :forum_post, thread: }
    end

    get api_forum_threads_path(order: "oldest"), headers: @headers, as: :json
    assert_equal areas.map(&:id), response.parsed_body["threads"].pluck("id")

    get api_forum_thread_path(areas.first), headers: @headers, as: :json
    assert_response :ok

    patch api_forum_thread_path(areas.first), params: { locked: true }, headers: @headers, as: :json
    assert_response :ok
    assert areas.first.reload.locked?
  end
end
