require "test_helper"

class Forum::ThreadsControllerTest < ActionDispatch::IntegrationTest
  test "shows a thread and a page of its posts" do
    thread = create :forum_thread, title: "Hello forum", category: Forum::Category.find(:support_translation)
    create(:forum_post, thread:)

    get forum_thread_path(thread.slug, thread)

    assert_response :ok
    assert_inertia_component "Forum/Threads/Show"
    assert_inertia_props(viewerState: nil, postNumber: nil, unwatch: nil)
    assert_equal "Hello forum", inertia.props[:thread][:title]
    assert_equal "support", inertia.props[:thread][:category][:parent][:id]
    assert_equal([1], inertia.props[:posts][:results].map { |p| p[:number] })
    assert_equal(
      { "currentPage" => 1, "totalCount" => 1, "totalPages" => 1, "perPage" => Forum::Post::PER_PAGE },
      inertia.props[:posts][:meta]
    )
    assert_no_inertia_prop :replyDraft
  end

  test "a reputation token for a thread imported from Discourse links to the thread's page" do
    thread = create :forum_thread, id: 104_579, discourse_id: 104_579, slug: "loops-in-ruby", title: "Loops in Ruby"
    create(:forum_post, thread:)
    token = User::ReputationToken::Create.(create(:user), :forum_help, thread:, level: :solved)

    get URI(token.rendering_data[:internal_url]).path

    assert_response :ok
    assert_inertia_component "Forum/Threads/Show"
    assert_equal "Loops in Ruby", inertia.props[:thread][:title]
  end

  test "a moderator gets what the thread's dropdowns need, apart from the tracks" do
    category = Forum::Category.find(:off_topic)
    thread = create :forum_thread, category: category
    sign_in! create(:user, roles: [:moderator])

    get forum_thread_path(thread.slug, thread)

    assert_includes inertia.props[:moderation][:categories].map { |c| c[:id] }, category.id
    refute inertia.props[:moderation].key?(:tracks)
  end

  test "a moderator gets the numbers of the posts to check on every page of the thread" do
    thread = create :forum_thread
    (Forum::Post::PER_PAGE + 1).times { create(:forum_post, thread:) }
    flagged = create :forum_post, thread:, moderation_status: :flagged
    sign_in! create(:user, roles: [:moderator])

    get forum_thread_path(thread.slug, thread)

    assert_equal [flagged.number], inertia.props[:moderation][:postsToCheck]
  end

  test "a post's URL shows the page that holds it" do
    thread = create :forum_thread
    last_number = Forum::Post::PER_PAGE + 2
    last_number.times { create :forum_post, thread: }

    get forum_thread_post_path(thread.slug, thread, last_number)

    assert_inertia_props(postNumber: last_number)
    assert_equal([Forum::Post::PER_PAGE + 1, last_number], inertia.props[:posts][:results].map { |p| p[:number] })
  end

  test "has what the signed-in user can do" do
    sign_in!
    thread = create :forum_thread, user: @current_user
    first = create :forum_post, thread:, user: @current_user
    theirs = create(:forum_post, thread:)
    reply = create :forum_post, thread:, user: @current_user
    Forum::Post::Like.(theirs, @current_user)

    get forum_thread_path(thread.slug, thread)

    assert_inertia_props(
      viewerState: {
        likedPostIds: [theirs.id], editablePostIds: [first.id, reply.id], deletablePostIds: [first.id, reply.id],
        deletingOpeningPostDeletesThread: false,
        canDeleteThread: false,
        canEditTitle: true,
        canMarkResolution: true,
        canReply: true,
        isWatching: false,
        canReport: false,
        reportedPostIds: []
      }
    )
  end

  test "a signed-in reader's page listens for changes to the thread, and a signed-out visitor's doesn't" do
    thread = create :forum_thread
    create(:forum_post, thread:)

    get forum_thread_path(thread.slug, thread)
    assert_empty inertia.live_props

    sign_in!
    get forum_thread_path(thread.slug, thread)
    assert_equal_arrays %w[moderation posts thread viewerState], inertia.live_props.keys
    # The browser only reloads a live prop if it finds it on the page by name.
    assert_empty inertia.live_props.keys - inertia.props.keys

    channels = inertia.live_props.values.flat_map { |prop| prop[:listeners] }.map { |listener| listener[:channel][:name] }
    assert_equal ["inertia:#{thread.to_gid_param}"], channels.map { |name| InertiaRails::LiveStream.verified(name) }.uniq
  end

  test "a signed-in reader's list listens to the categories it covers that they can see" do
    get forum_root_path
    assert_empty inertia.live_props

    sign_in!
    get forum_root_path
    assert_equal_arrays %w[counts tabCounts threadStates threads], inertia.live_props.keys
    assert_empty inertia.live_props.keys - inertia.props.keys
    assert_equal_arrays Forum::Category.visible_to(@current_user).map(&:key), live_categories
    refute_includes live_categories, "building_moderators"

    get forum_category_path(Forum::Category.find(:building))
    assert_equal_arrays %w[building building_forum building_snippets building_representations], live_categories

    sign_in! create(:user, roles: [:moderator])
    get forum_category_path(Forum::Category.find(:building))
    assert_equal_arrays %w[building building_forum building_snippets building_representations building_moderators], live_categories
  end

  test "a deleted opening post is a placeholder for everyone, moderators included" do
    thread = create :forum_thread
    create(:forum_post, thread:, number: 1, deleted_at: Time.current)
    create(:forum_post, thread:)

    [nil, thread.user, create(:user, roles: [:moderator])].each do |user|
      sign_in!(user) if user
      get forum_thread_path(thread.slug, thread)

      placeholder = inertia.props[:posts][:results].first
      assert_equal [1, true, nil, ""], placeholder.values_at(:number, :isDeleted, :author, :contentMarkdown)
    end
  end

  test "a link to a deleted post opens the page where it was" do
    thread = create :forum_thread
    deleted_number = Forum::Post::PER_PAGE + 2
    posts = Array.new(deleted_number + 3) { create :forum_post, thread: }
    Forum::Post::Delete.(posts[deleted_number - 1])

    get forum_thread_post_path(thread.slug, thread, deleted_number)

    assert_response :ok
    assert_inertia_props(postNumber: deleted_number)
    assert_equal 2, inertia.props[:posts][:meta][:currentPage]
  end

  test "a disabled author's reply is left out for everyone, as a deleted one is, and a flagged one is being checked" do
    thread = create :forum_thread
    create(:forum_post, thread:)
    flagged = create :forum_post, thread:, moderation_status: :flagged
    create :forum_post, thread:, moderation_status: :author_disabled

    get forum_thread_path(thread.slug, thread)
    results = inertia.props[:posts][:results]
    assert_equal([1, flagged.number], results.map { |p| p[:number] })
    assert results.second[:isBeingChecked]

    sign_in! create(:user, roles: [:moderator])
    get forum_thread_path(thread.slug, thread)
    assert_equal([1, flagged.number], inertia.props[:posts][:results].map { |p| p[:number] })
  end

  test "an opening post waiting for Jev shows as being checked once someone else has replied" do
    thread = create :forum_thread
    create :forum_post, thread:, user: thread.user, moderation_status: :unchecked_presume_unsafe
    create(:forum_post, thread:)

    get forum_thread_path(thread.slug, thread)

    assert_response :ok
    opening, reply = inertia.props[:posts][:results]
    assert_equal [1, true, false, nil], opening.values_at(:number, :isBeingChecked, :isDeleted, :author)
    assert_equal "Here is my question.", reply[:contentMarkdown]
  end

  test "a reported post by a trusted author is reported to moderators, and normal for everyone else" do
    create :user, :system
    thread = create :forum_thread
    create(:forum_post, thread:)
    reported = create :forum_post, thread:, user: create(:user, roles: [:staff]), content_markdown: "Hello"
    Moderation::ReportContent.(reported, create(:user, roles: [:staff]), "Rude")
    item = reported.reload.moderation_items.sole

    get forum_thread_path(thread.slug, thread)
    assert_equal ["Hello", nil], inertia.props[:posts][:results].second.values_at(:contentMarkdown, :moderation)

    sign_in! reported.user
    get forum_thread_path(thread.slug, thread)
    assert_nil inertia.props[:posts][:results].second[:moderation]

    moderator = create :user, roles: [:moderator]
    sign_in! moderator
    get forum_thread_path(thread.slug, thread)
    assert_equal({ "state" => "reported", "reviewItemId" => item.id }, inertia.props[:posts][:results].second[:moderation])

    Moderation::ApprovePost.(reported, moderator)
    get forum_thread_path(thread.slug, thread)
    assert_nil inertia.props[:posts][:results].second[:moderation]
  end

  test "loads the reply's draft when the dock asks for it" do
    sign_in!
    thread = create :forum_thread
    create :forum_draft, user: @current_user, key: "reply-#{thread.id}", content_markdown: "Half a reply"

    get forum_thread_path(thread.slug, thread)
    inertia_reload_only :reply_draft

    assert_equal "Half a reply", inertia.props[:replyDraft][:contentMarkdown]
  end

  test "loads the new-thread composer's data when a page asks for it" do
    sign_in!
    category = Forum::Category.find(:off_topic)
    create :forum_draft, user: @current_user, key: Forum::Draft::NEW_THREAD_KEY, content_markdown: "Half a thread"

    get forum_root_path
    assert_no_inertia_prop :newThread

    inertia_reload_only :new_thread

    new_thread = inertia.props[:newThread]
    assert_includes new_thread[:categories].map { |c| c[:id] }, category.id
    refute new_thread.key?(:tracks)
    assert_equal "Half a thread", new_thread[:draft][:contentMarkdown]
  end

  test "redirects a wrong slug permanently" do
    thread = create :forum_thread

    get forum_thread_path("wrong", thread)
    assert_response :moved_permanently
    assert_redirected_to forum_thread_path(thread.slug, thread)

    get forum_thread_post_path("wrong", thread, 3)
    assert_redirected_to forum_thread_post_path(thread.slug, thread, 3)

    get forum_thread_path("wrong", thread, unwatch: "abc")
    assert_redirected_to forum_thread_path(thread.slug, thread, unwatch: "abc")
  end

  test "an email's unwatch link opens the thread with what its modal needs, and changes nothing" do
    watch = create :forum_thread_watch
    thread = watch.thread
    token = Forum::UnwatchToken.generate(watch.user, thread, nil)
    Forum::ThreadsController.any_instance.expects(:cache_public_action!).never

    get forum_thread_path(thread.slug, thread, unwatch: token)

    assert_response :ok
    assert_inertia_component "Forum/Threads/Show"
    assert_equal({ "isValid" => true, "token" => token, "category" => nil, "isViewer" => false }, inertia.props[:unwatch])
    assert watch.reload.watching?
  end

  test "an unwatch link knows when the person it is for is signed in" do
    watch = create :forum_thread_watch
    thread = watch.thread
    token = Forum::UnwatchToken.generate(watch.user, thread, nil)

    sign_in!
    get forum_thread_path(thread.slug, thread, unwatch: token)
    refute inertia.props[:unwatch][:isViewer]

    sign_in!(watch.user)
    get forum_thread_path(thread.slug, thread, unwatch: token)
    assert inertia.props[:unwatch][:isViewer]
  end

  test "an unwatch link from a new-thread email offers the category" do
    thread = create :forum_thread
    category_watch = create(:forum_category_watch, category: thread.category)
    token = Forum::UnwatchToken.generate(category_watch.user, thread, thread.category)

    get forum_thread_path(thread.slug, thread, unwatch: token)

    assert_equal({ "id" => thread.category.key, "name" => thread.category.name }, inertia.props[:unwatch][:category])
    assert category_watch.reload
  end

  test "an unwatch link from a filtered watch's email names the list" do
    thread = create :forum_thread, category: Forum::Category.find(:programming)
    token = Forum::UnwatchToken.generate(create(:user), thread, thread.category, { track_id: create(:track, title: "Ruby").id })

    get forum_thread_path(thread.slug, thread, unwatch: token)

    assert_equal({ "id" => "programming", "name" => "Programming › Ruby" }, inertia.props[:unwatch][:category])
  end

  test "a bad unwatch token, or one for another thread, is not valid" do
    watch = create :forum_thread_watch
    thread = watch.thread
    token = Forum::UnwatchToken.generate(watch.user, thread, nil)
    other = create :forum_thread

    get forum_thread_path(thread.slug, thread, unwatch: "#{token}x")
    assert_response :ok
    assert_equal({ "isValid" => false }, inertia.props[:unwatch])

    get forum_thread_path(other.slug, other, unwatch: token)
    assert_equal({ "isValid" => false }, inertia.props[:unwatch])
    assert watch.reload.watching?
  end

  test "a thread in the moderators' category is a 404 for everyone but moderators" do
    thread = create :forum_thread, category: Forum::Category.find(:building_moderators)

    get forum_thread_path(thread.slug, thread)
    assert_response :not_found

    # The wrong slug gives nothing away either.
    get forum_thread_path("wrong", thread)
    assert_response :not_found

    sign_in!
    get forum_thread_path(thread.slug, thread)
    assert_response :not_found
  end

  test "moderators can see a thread in the moderators' category" do
    thread = create :forum_thread, category: Forum::Category.find(:building_moderators)
    sign_in! create(:user, roles: [:moderator])

    get forum_thread_path(thread.slug, thread)

    assert_response :ok
    refute_includes response.headers["Cache-Control"].to_s, "public"
  end

  test "new has what the composer needs" do
    category = Forum::Category.find(:off_topic)
    track = create :track, :random_slug
    sign_in!
    create :forum_draft, user: @current_user, title: "Half a title"

    get forum_new_thread_path(category: category.id, track: track.slug, exercise: "bob")

    assert_response :ok
    assert_inertia_component "Forum/Threads/New"
    assert_inertia_props(initialCategoryId: category.id, initialTrackSlug: track.slug, initialExerciseSlug: "bob")
    assert_equal(%w[programming support building off_topic], inertia.props[:categories].map { |c| c[:id] })
    assert_equal "Half a title", inertia.props[:draft][:title]
  end

  test "new offers the moderators-only categories to a moderator, and leaves the tracks to the picker" do
    sign_in! create(:user, roles: [:moderator])

    get forum_new_thread_path

    assert_equal(%w[announcements programming support building off_topic bootcamp], inertia.props[:categories].map { |c| c[:id] })
    assert_no_inertia_prop :tracks
  end

  test "new needs a signed-in user, and comes back" do
    get forum_new_thread_path

    assert_redirected_to new_user_session_path
    assert_equal "/forum/new", session["user_return_to"]
  end

  test "new needs an onboarded user" do
    sign_in! create(:user, :not_onboarded)

    get forum_new_thread_path

    assert_redirected_to user_onboarding_path
  end

  test "the list shows the latest threads to a signed-out visitor" do
    thread = create :forum_thread, category: Forum::Category.find(:off_topic)
    create :forum_thread, category: Forum::Category.find(:building_moderators)

    get forum_root_path

    assert_response :ok
    assert_inertia_component "Forum/Threads/Index"
    assert_inertia_props(viewer: nil, threadStates: {}, order: "latest", filter: nil, category: nil, track: nil, mine: [])
    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
    assert_equal(%w[announcements programming support building off_topic], inertia.props[:categories].map { |c| c[:id] })
    assert_inertia_props(counts: nil, tabCounts: nil)
    assert_no_inertia_prop :newThread
  end

  test "the list orders by top and pages" do
    Forum::Thread::Retrieve.expects(:call).
      with(category: nil, track: nil, exercise: nil, locale: nil, order: :top, page: 2, user: nil, mine: [], status: nil, filter: nil).
      returns(Forum::Thread.page(2))

    get forum_root_path(order: "top", page: 2)

    assert_inertia_props(order: "top")
  end

  test "the list has the signed-in user's markers" do
    thread = create :forum_thread
    3.times { create :forum_post, thread: }
    sign_in!
    create :forum_thread_reading, :watched, user: @current_user, thread:, last_read_post_number: 1

    get forum_root_path

    assert_inertia_props(viewer: { handle: @current_user.handle, isOnboarded: true, isModerator: false })
    assert_equal(
      { "lastReadPostNumber" => 1, "unreadCount" => 2, "hasNewerPosts" => true, "isNew" => false },
      inertia.props[:threadStates][thread.id.to_s]
    )
  end

  test "the list can be unread or new threads" do
    unread = create :forum_thread
    3.times { create :forum_post, thread: unread }
    fresh = create :forum_thread
    sign_in!
    create :forum_thread_reading, :watched, user: @current_user, thread: unread, last_read_post_number: 1

    get forum_root_path(filter: "unread")
    assert_inertia_props(filter: "unread")
    assert_equal([unread.id], inertia.props[:threads][:results].map { |t| t[:id] })

    get forum_root_path(filter: "new")
    assert_equal([fresh.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "the personal lists need a signed-in user" do
    get forum_root_path(filter: "unread")
    assert_redirected_to new_user_session_path

    get forum_root_path(mine: "started")
    assert_redirected_to new_user_session_path
  end

  test "the list ignores an unknown filter and unknown kinds of mine" do
    get forum_root_path(filter: "liked", mine: "nonsense")

    assert_response :ok
    assert_inertia_props(filter: nil, mine: [])
  end

  test "the list can be read by a user who hasn't onboarded" do
    sign_in! create(:user, :not_onboarded)

    get forum_root_path

    assert_response :ok
    assert_inertia_props(viewer: { handle: @current_user.handle, isOnboarded: false, isModerator: false })
  end

  test "the list shows each restricted area of Building Exercism to its own audience" do
    open_areas = %w[building-exercism/forum building-exercism/snippets building-exercism/representations]
    {
      create(:user) => open_areas,
      create(:user, roles: [:moderator]) => [*open_areas, "building-exercism/moderators"],
      create(:user, roles: [:maintainer_admin]) => [*open_areas, "building-exercism/maintainer-admins"]
    }.each do |user, paths|
      sign_in! user
      get forum_root_path

      building = inertia.props[:categories].find { |c| c[:id] == "building" }
      assert_equal(paths, building[:subcategories].map { |c| c[:path] })
    end
  end

  test "mine lists the threads the user started, is involved in or watches, and the tabs count them" do
    category = Forum::Category.find(:programming)
    sign_in!
    started = create :forum_thread, category:, user: @current_user
    watched = create :forum_thread, category: category
    create :forum_thread_watch, thread: watched, user: @current_user
    create :forum_thread, category: category

    get forum_root_path(mine: "started,watching,bogus")

    assert_inertia_props(mine: %w[started watching])
    assert_equal_arrays([started.id, watched.id], inertia.props[:threads][:results].map { |t| t[:id] })
    assert_equal({ "unread" => 0, "new" => 2 }, inertia.props[:tabCounts])
    assert_equal(expected_counts(programming: 3), inertia.props[:counts])
  end

  test "status lists resolved or unresolved threads for anyone" do
    category = Forum::Category.find(:programming)
    solved = create(:forum_thread, category:)
    solved.update!(resolution_post: create(:forum_post, thread: solved))
    unsolved = create(:forum_thread, category:)

    { "resolved" => solved, "unresolved" => unsolved }.each do |status, thread|
      get forum_root_path(status:)

      assert_inertia_props(status:)
      assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
    end

    get forum_root_path(status: "nonsense")
    assert_inertia_props(status: nil)
    assert_equal 2, inertia.props[:threads][:results].size
  end

  test "the old status names still work" do
    category = Forum::Category.find(:programming)
    solved = create(:forum_thread, category:)
    solved.update!(resolution_post: create(:forum_post, thread: solved))
    unsolved = create(:forum_thread, category:)

    { "solved" => [solved, "resolved"], "answered" => [solved, "resolved"],
      "unsolved" => [unsolved, "unresolved"] }.each do |old, (thread, status)|
      get forum_root_path(status: old)

      assert_inertia_props(status:)
      assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
    end
  end

  test "a category shows its subcategories' threads" do
    category = Forum::Category.find(:support)
    thread = create :forum_thread, category: Forum::Category.find(:support_translation)
    create :forum_thread

    get "/forum/support"

    assert_response :ok
    assert_inertia_component "Forum/Threads/Index"
    assert_equal "support", inertia.props[:category][:path]
    listed = inertia.props[:categories].find { |c| c[:id] == category.id }
    assert_equal(
      %w[questions translation accessibility exercises-and-content account other].map { |slug| "support/#{slug}" },
      listed[:subcategories].map { |c| c[:path] }
    )
    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "a subcategory shows its parent's tree" do
    category = Forum::Category.find(:support)
    thread = create :forum_thread, category: Forum::Category.find(:support_translation)
    create :forum_thread, category: category

    get "/forum/support/translation"

    assert_equal "support/translation", inertia.props[:category][:path]
    assert_equal "support", inertia.props[:category][:parentId]
    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "a category 404s when unknown" do
    get "/forum/nope"

    assert_response :not_found
  end

  test "the moderators' category is a 404 for everyone but moderators, and never cached" do
    Forum::ThreadsController.any_instance.expects(:cache_public_action!).never

    get "/forum/building-exercism/moderators"
    assert_response :not_found

    sign_in!
    get "/forum/building-exercism/moderators"
    assert_response :not_found
  end

  test "moderators can see the moderators' category" do
    thread = create :forum_thread, category: Forum::Category.find(:building_moderators)
    sign_in! create(:user, roles: [:moderator])

    get "/forum/building-exercism/moderators"

    assert_response :ok
    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
    refute_includes response.headers["Cache-Control"].to_s, "public"
  end

  test "the maintainer admins' category is for maintainer admins, and not for other moderators" do
    sign_in! create(:user, roles: [:moderator])
    get "/forum/building-exercism/maintainer-admins"
    assert_response :not_found

    sign_in! create(:user, roles: [:maintainer_admin])
    get "/forum/building-exercism/maintainer-admins"
    assert_response :ok
  end

  test "a track-specific category filters by track, or by General" do
    category = Forum::Category.find(:programming)
    ruby = create :track, :random_slug
    on_ruby = create :forum_thread, category:, track: ruby
    general = create :forum_thread, category: category
    create :forum_thread, category: category, track: create(:track, :random_slug)

    get "/forum/programming/#{ruby.slug}"
    assert_inertia_props(track: ruby.slug, exercise: nil)
    assert_equal({ "slug" => ruby.slug, "title" => ruby.title, "iconUrl" => ruby.icon_url }, inertia.props[:selectedTrack])
    assert_equal([on_ruby.id], inertia.props[:threads][:results].map { |t| t[:id] })

    get "/forum/programming/general"
    assert_inertia_props(track: "general", selectedTrack: nil)
    assert_equal([general.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "a track's list can be narrowed to one of its exercises" do
    category = Forum::Category.find(:programming)
    track = create :track, :random_slug
    bob = create(:practice_exercise, track:, slug: "bob", title: "Bob")
    on_bob = create(:forum_thread, category:, track:, exercise: bob)
    create(:forum_thread, category:, track:)

    get "/forum/programming/#{track.slug}/bob"

    assert_response :ok
    assert_inertia_props(track: track.slug, exercise: { slug: "bob", title: "Bob" })
    assert_equal([on_bob.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "an area comes before the track, and only Exercises & Content has tracks" do
    area = Forum::Category.find(:support_content)
    track = create :track, :random_slug
    in_area = create(:forum_thread, category: area, track:)
    create(:forum_thread, category: area)

    get "/forum/support/exercises-and-content/#{track.slug}"

    assert_equal area.id, inertia.props[:category][:id]
    assert_inertia_props(track: track.slug)
    assert_equal([in_area.id], inertia.props[:threads][:results].map { |t| t[:id] })

    get "/forum/support/#{track.slug}"
    assert_response :not_found

    get "/forum/support/translation/#{track.slug}"
    assert_response :not_found
  end

  test "an area's old slug redirects to its list, keeping the track and the query" do
    track = create :track, :random_slug

    get "/forum/support/content/#{track.slug}?order=top"

    assert_redirected_to "/forum/support/exercises-and-content/#{track.slug}?order=top"
    assert_response :moved_permanently
  end

  test "a Translation list can be filtered by language, with a pinned thread first" do
    area = Forum::Category.find(:support_translation)
    pinned = create(:forum_thread, category: area, locale: "pt-BR", pinned_at: 1.day.ago, last_posted_at: 3.days.ago)
    newer = create(:forum_thread, category: area, locale: "pt-BR", last_posted_at: 1.hour.ago)
    create(:forum_thread, category: area, locale: "de", pinned_at: 1.day.ago)
    create(:forum_thread, category: area)

    get "/forum/support/translation/pt-BR"

    assert_response :ok
    assert_inertia_props(locale: "pt-BR")
    assert_equal([pinned.id, newer.id], inertia.props[:threads][:results].map { |t| t[:id] })
    assert_includes inertia.props[:meta]["title"], "português do Brasil (Brazilian Portuguese)"

    get "/forum/support/translation/xx"
    assert_response :not_found
  end

  test "a list path that names nothing is a 404" do
    track = create :track, :random_slug
    create(:practice_exercise, track:, slug: "bob")

    [
      "/forum/off-topic/#{track.slug}",
      "/forum/programming/nope",
      "/forum/programming/#{track.slug}/nope",
      "/forum/programming/#{track.slug}/bob/more",
      "/forum/programming/general/bob"
    ].each do |path|
      get path

      assert_response :not_found, path
    end
  end

  test "a list ignores query keys that aren't its own" do
    get "/forum/support?track=ruby&exercise=bob&use_route=about&controller=about"

    assert_response :ok
  end

  test "Questions has its own list" do
    thread = create :forum_thread, title: "Is there a dark mode?", category: Forum::Category.find(:support_questions)

    get "/forum/support/questions"

    assert_response :ok
    assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
  end

  test "a list's head tags name its track and exercise" do
    description = Forum::Category.find(:programming).description
    track = create :track, :random_slug, title: "Ruby"
    create(:practice_exercise, track:, slug: "bob", title: "Bob")

    get "/forum/programming/#{track.slug}/bob"

    meta = inertia.props[:meta]
    assert_equal "Programming - Ruby - Bob | Exercism", meta["title"]
    assert_equal "Threads about the Bob exercise on the Ruby track in Programming, on Exercism's community forum. #{description}",
      meta["description"]
    assert_equal "http://test.exercism.org/forum/programming/#{track.slug}/bob", meta["canonicalUrl"]

    get "/forum/programming/#{track.slug}", params: { order: "top" }

    meta = inertia.props[:meta]
    assert_equal "Programming - Ruby | Exercism", meta["title"]
    assert_equal "Threads about Ruby in Programming, on Exercism's community forum. #{description}", meta["description"]
    assert_equal "http://test.exercism.org/forum/programming/#{track.slug}", meta["canonicalUrl"]

    get "/forum/programming"

    assert_equal description, inertia.props[:meta]["description"]
  end

  test "the list is retrieved once for a page, and not for a visit that doesn't ask for it" do
    sign_in!
    Forum::Thread::Retrieve.expects(:call).once.returns(Forum::Thread.page(1))

    get forum_root_path
    inertia_reload_only :new_thread
  end

  test "a category's list says whether the user watches it" do
    category = Forum::Category.find(:off_topic)
    user = create :user
    create(:forum_category_watch, user:, category:)
    sign_in!(user)

    get "/forum/off-topic"

    assert_equal({ "isWatching" => true, "watchingWithin" => nil }, inertia.props[:categoryViewerState])
  end

  test "a filtered list says whether the user watches exactly that list, or a wider one" do
    track = create :track, title: "Ruby"
    user = create :user
    create(:forum_category_watch, user:, category: Forum::Category.find(:programming), track:)
    create :practice_exercise, track:, slug: "bob"
    sign_in!(user)

    {
      "/forum/programming" => [false, nil],
      "/forum/programming/ruby" => [true, nil],
      "/forum/programming/ruby/bob" => [false, "Programming › Ruby"],
      "/forum/programming/general" => [false, nil]
    }.each do |path, (is_watching, watching_within)|
      get path
      assert_equal({ "isWatching" => is_watching, "watchingWithin" => watching_within }, inertia.props[:categoryViewerState])
    end
  end

  test "the list of all threads has no category viewer state" do
    sign_in!

    get forum_root_path

    assert_nil inertia.props[:categoryViewerState]
  end

  test "a partial reload of the list keeps its filters" do
    category = Forum::Category.find(:programming)
    sign_in!

    get "/forum/programming", params: { filter: "new", mine: "started", page: 2 }
    inertia_reload_only :threads, :threadStates, :counts, :tabCounts, :category, :category_viewer_state, :track, :mine, :status,
      :order, :filter

    assert_inertia_props(order: "latest", filter: "new", mine: ["started"])
    assert_equal category.id, inertia.props[:category][:id]
    assert_equal 2, inertia.props[:threads][:meta][:currentPage]
    assert_no_inertia_prop :categories
  end

  test "a choice on the list reloads every prop that differs between lists" do
    source = Rails.root.join("app", "javascript", "utils", "forum", "partial-reloads.ts").read
    reloaded = source[/THREAD_LIST_PROPS = \[(.*?)\]/m, 1].scan(/'(\w+)'/).flatten
    # Leave out the props that stay the same on every list, because a choice
    # keeps them. Inertia adds errors to every response, and i18n goes out on
    # full page loads.
    shared = %w[viewer categories errors i18n]

    get forum_root_path

    # Live props are in camelCase, and the others in snake_case.
    assert_equal_arrays (inertia.props.keys.map { |key| key.to_s.underscore } - shared), reloaded.map(&:underscore)
  end

  test "a partial reload of the list brings its new exercise and head tags" do
    track = create :track, :random_slug, title: "Ruby"
    create(:practice_exercise, track:, slug: "bob", title: "Bob")

    get "/forum/programming/#{track.slug}/bob", headers: inertia_headers.merge(
      "X-Inertia-Partial-Component" => "Forum/Threads/Index",
      "X-Inertia-Partial-Data" => "exercise,meta"
    )

    props = response.parsed_body["props"]
    assert_equal({ "slug" => "bob", "title" => "Bob" }, props["exercise"])
    assert_equal "Programming - Ruby - Bob | Exercism", props["meta"]["title"]
  end

  test "an Inertia response is never public" do
    Forum::ThreadsController.any_instance.expects(:cache_public_action!).never

    get forum_root_path, headers: inertia_headers

    assert_equal "private, no-store", response.headers["Cache-Control"]
  end

  test "a page load of the list can be cached" do
    Forum::ThreadsController.any_instance.expects(:cache_public_action!).with(edge_ttl: 10.minutes)

    get forum_root_path

    assert_response :ok
  end

  private
  # The counts for a user who can see the categories for everyone: every
  # top-level category, with zero for those not given.
  def expected_counts(**counts)
    categories = Forum::Category.visible_to(nil).reject(&:parent).map do |c|
      { "id" => c.key, "count" => counts.fetch(c.key.to_sym, 0) }
    end
    { "all" => counts.values.sum, "categories" => categories }
  end

  def inertia_headers
    { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version, "X-Requested-With" => "XMLHttpRequest" }
  end

  test "the bootcamp category and its threads are for bootcamp members and moderators" do
    thread = create :forum_thread, category: Forum::Category.find(:bootcamp)
    attendee = create :user
    attendee.data.update!(bootcamp_attendee: true)

    get "/forum/bootcamp"
    assert_response :not_found
    get forum_thread_path(thread.slug, thread)
    assert_response :not_found

    sign_in!
    get "/forum/bootcamp"
    assert_response :not_found
    get forum_thread_path(thread.slug, thread)
    assert_response :not_found

    [attendee, create(:user, roles: [:moderator])].each do |user|
      sign_in! user
      get "/forum/bootcamp"
      assert_response :ok
      assert_equal([thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
      get forum_thread_path(thread.slug, thread)
      assert_response :ok
    end
  end

  test "bootcamp members and moderators see the bootcamp category's card, and its threads in All threads" do
    bootcamp_thread = create :forum_thread, category: Forum::Category.find(:bootcamp)
    general_thread = create :forum_thread, category: Forum::Category.find(:off_topic)
    attendee = create :user
    attendee.data.update!(bootcamp_attendee: true)

    sign_in!
    get forum_root_path
    assert_equal(%w[announcements programming support building off_topic], inertia.props[:categories].map { |c| c[:id] })
    assert_equal([general_thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
    assert_equal 1, inertia.props[:counts]["all"]

    [attendee, create(:user, roles: [:moderator])].each do |user|
      sign_in! user
      get forum_root_path
      assert_equal(%w[announcements programming support building off_topic bootcamp], inertia.props[:categories].map { |c| c[:id] })
      assert_equal_arrays([general_thread.id, bootcamp_thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
      assert_equal 2, inertia.props[:counts]["all"]
      assert_equal 1, inertia.props[:counts]["categories"].find { |c| c["id"] == "bootcamp" }["count"]
    end
  end

  test "moderators see the moderators' threads in All threads, and everyone else doesn't" do
    staff_thread = create :forum_thread, category: Forum::Category.find(:building_moderators)
    general_thread = create :forum_thread, category: Forum::Category.find(:off_topic)
    create :forum_thread, category: Forum::Category.find(:building_maintainer_admins)

    sign_in!
    get forum_root_path
    assert_equal([general_thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
    assert_equal 1, inertia.props[:counts]["all"]

    sign_in! create(:user, roles: [:moderator])
    get forum_root_path
    assert_equal_arrays([general_thread.id, staff_thread.id], inertia.props[:threads][:results].map { |t| t[:id] })
    assert_equal 2, inertia.props[:counts]["all"]
  end

  def live_categories
    inertia.live_props[:threads][:listeners].map do |listener|
      InertiaRails::LiveStream.verified(listener[:channel][:name]).delete_prefix("inertia:forum_category:")
    end
  end
end
