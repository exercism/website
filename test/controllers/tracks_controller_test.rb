require "test_helper"

class TracksControllerTest < ActionDispatch::IntegrationTest
  test "index: renders correctly for external" do
    track = create :track

    get tracks_url(track)
    assert_template "tracks/index"
  end

  test "index: renders correctly for internal" do
    sign_in!

    track = create :track

    get tracks_url(track)
    assert_template "tracks/index"
  end

  test "index: ignores the status filter for a signed-out visitor" do
    create :track

    get tracks_url(status: "joined")

    assert_response :ok
    assert_template "tracks/index"
  end

  test "index: ignores an unknown status filter" do
    sign_in!
    create :track

    get tracks_url(status: "foobar")

    assert_response :ok
    assert_template "tracks/index"
  end

  test "show: 406s for a signed-out visitor asking for JSON" do
    track = create :track, active: true

    get track_url(track), headers: { "Accept" => "application/json" }

    assert_response :not_acceptable
  end

  test "show: 404s silently for missing track" do
    get track_url('foobar')

    assert_rendered_404
  end

  test "show: renders correctly for active track" do
    track = create :track, active: true

    get track_url(track)

    assert_response :ok
  end

  test "show: renders correctly for inactive track but user is a maintainer" do
    user = create :user, roles: [:maintainer]
    sign_in!(user)
    track = create :track, active: false
    create(:hello_world_exercise, track:)
    create(:user_track, user:, track:)

    get track_url(track)

    assert_response :ok
  end

  test "show: lists the track's forum threads and links to the track's Programming threads" do
    track = create :track, active: true, slug: "ruby"
    create(:hello_world_exercise, track:)
    thread = create(:forum_thread, track: track, title: "Help with Ruby blocks")
    create :forum_thread, title: "Unrelated thread"
    user = create :user
    create(:user_track, user:, track:)
    sign_in!(user)

    get track_url(track)

    assert_response :ok
    assert_select "a[href='#{forum_thread_url(thread.slug, thread)}']", text: /Help with Ruby blocks/
    assert_select "a[href='/forum/programming/ruby']"
    assert_select "a", text: /Unrelated thread/, count: 0
  end

  test "show: links to the old forum while the forum is closed" do
    close_forum!
    track = create :track, active: true, slug: "ruby"
    create(:hello_world_exercise, track:)
    thread = create(:forum_thread, track: track, title: "Help with Ruby blocks")
    user = create :user
    create(:user_track, user:, track:)
    sign_in!(user)

    get track_url(track)

    assert_response :ok
    assert_select "a[href='https://forum.exercism.org/t/#{thread.slug}/#{thread.id}']", text: /Help with Ruby blocks/
    assert_select "a[href='https://forum.exercism.org/c/programming/ruby']"
  end

  test "show: has no forum section if no thread is about the track" do
    track = create :track, active: true
    create(:hello_world_exercise, track:)
    create :forum_thread
    user = create :user
    create(:user_track, user:, track:)
    sign_in!(user)

    get track_url(track)

    assert_response :ok
    assert_select "section h3", text: "From the Forum…", count: 0
  end

  test "show: 404s silently for inactive track and user is not a maintainer" do
    user = create :user, roles: []
    sign_in!(user)
    track = create :track, active: false
    create(:user_track, user:, track:)

    get track_url(track)

    assert_rendered_404
  end

  # The updates article is wrapped in a fragment cache, and perform_caching is
  # off for the rest of the suite, so without turning it on here nothing would
  # ever exercise the cached branch of that block.
  test "show: renders the cached updates article on both a miss and a hit" do
    user = create :user
    track = create :track, active: true
    create(:hello_world_exercise, track:)
    create(:user_track, user:, track:)

    sign_in!(user)

    with_caching do
      get track_url(track)

      assert_response :ok
      assert_select "section.contributors-section"
      assert_select "section.updates-section"

      # Proves the second render is served from the fragment rather than being
      # rebuilt: the contributor search is the expensive thing inside it.
      Track.any_instance.expects(:top_contributors).never

      get track_url(track)

      assert_response :ok
      assert_select "section.contributors-section"
      assert_select "section.updates-section"
    end
  end

  test "show: the external header takes the concepts clause through the catalogs" do
    track = create :track, slug: "ruby", title: "Ruby", course: true
    create(:concept, track:)
    num_concepts = track.reload.num_concepts

    get track_url(track)
    assert_includes response.body, "grouped into #{num_concepts} Ruby Concepts,"

    with_published_translations(hu: { backend: { tracks: { about: { header: {
      concepts_part_course: "amelyek %<num_concepts>s %<track_title>s fogalomba vannak csoportosítva,"
    } } } } }) do
      get track_url(track, locale: :hu)
      assert_includes response.body, "amelyek #{num_concepts} Ruby fogalomba vannak csoportosítva,"
      refute_includes response.body, "grouped into"
    end
  end

  test "show: the external header omits the concepts clause off-course" do
    track = create :track, slug: "ruby", title: "Ruby", course: false

    get track_url(track)
    refute_includes response.body, "grouped into"
  end

  test "about shows for joined member" do
    user = create :user
    track = create :track
    create(:practice_exercise, track:)
    create(:user_track, user:, track:)

    sign_in!(user)
    get about_track_url(track)

    assert_response :ok
  end

  test "about redirects for non-joined member" do
    track = create :track
    get about_track_url(track)

    sign_in!
    assert_redirected_to track_url(track)
  end

  test "about redirects for external user" do
    track = create :track
    get about_track_url(track)

    sign_in!
    assert_redirected_to track_url(track)
  end
end
