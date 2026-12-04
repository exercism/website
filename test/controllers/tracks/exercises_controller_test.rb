require "test_helper"

class Tracks::ExercisesControllerTest < ActionDispatch::IntegrationTest
  test "index: renders correctly for external" do
    track = create :track

    get track_exercises_url(track)
    assert_template "tracks/exercises/index"
  end

  test "index: renders correctly for joined" do
    user = create :user
    track = create :track
    create(:user_track, user:, track:)

    sign_in!(user)

    get track_exercises_url(track)
    assert_template "tracks/exercises/index"
  end

  test "index: renders correctly for unjoined" do
    user = create :user
    track = create :track

    sign_in!(user)

    get track_exercises_url(track)
    assert_template "tracks/exercises/index"
  end

  test "index: renders correctly for inactive track and user is a maintainer" do
    user = create :user, roles: [:maintainer]
    track = create :track, active: false

    sign_in!(user)

    get track_exercises_url(track)

    assert_template "tracks/exercises/index"
  end

  test "index: 404s silently for inactive track and user is not a maintainer" do
    user = create :user
    track = create :track, active: false

    sign_in!(user)

    get track_exercises_url(track)

    assert_rendered_404
  end

  test "show: 404s silently for missing track" do
    get track_exercise_url('foobar', 'foobar')

    assert_rendered_404
  end

  test "show: 404s silently for missing exercise" do
    get track_exercise_url(create(:track), 'foobar')

    assert_rendered_404
  end

  test "show: 404s silently for inactive track and user is not a maintainer" do
    user = create :user
    track = create :track, active: false
    exercise = create(:practice_exercise, track:)

    sign_in!(user)

    get track_exercise_url(exercise.track, exercise)

    assert_rendered_404
  end

  test "show: renders correctly for inactive track and user is a maintainer" do
    user = create :user, roles: [:maintainer]
    track = create :track, active: false
    exercise = create(:practice_exercise, track:)

    sign_in!(user)

    get track_exercise_url(exercise.track, exercise)
    assert_template "tracks/exercises/show"
  end

  test "concept/show: renders correctly for external" do
    exercise = create :concept_exercise

    get track_exercise_url(exercise.track, exercise)
    assert_template "tracks/exercises/show"
  end

  test "concept/show: renders correctly for joined" do
    user = create :user
    exercise = create :concept_exercise
    create :user_track, user:, track: exercise.track

    sign_in!(user)

    get track_exercise_url(exercise.track, exercise)
    assert_template "tracks/exercises/show"
  end

  test "concept/show: renders correctly for unjoined" do
    user = create :user
    exercise = create :concept_exercise

    sign_in!(user)

    get track_exercise_url(exercise.track, exercise)
    assert_template "tracks/exercises/show"
  end

  test "practice/show: renders correctly for external" do
    track = create :track
    exercise = create(:practice_exercise, track:)

    get track_exercise_url(track, exercise)
    assert_template "tracks/exercises/show"
  end

  test "practice/show: renders correctly for joined" do
    user = create :user
    track = create :track
    create(:user_track, user:, track:)
    exercise = create(:practice_exercise, track:)

    sign_in!(user)

    get track_exercise_url(track, exercise)
    assert_template "tracks/exercises/show"
  end

  test "practice/show: renders correctly for unjoined" do
    user = create :user
    track = create :track
    exercise = create(:practice_exercise, track:)

    sign_in!(user)

    get track_exercise_url(track, exercise)
    assert_template "tracks/exercises/show"
  end

  # An up-to-date solution shows its exercise's latest docs, which can change
  # without the solution changing, so the exercise has to be part of the etag.
  test "show: includes the exercise in a student's etag" do
    user = create :user
    track = create :track
    exercise = create(:practice_exercise, track:)
    user_track = create(:user_track, user:, track:)
    solution = create(:practice_solution, user:, exercise:)
    sign_in!(user)

    Tracks::ExercisesController.any_instance.expects(:stale?).with(etag: [solution, nil, user_track, exercise]).returns(true)

    get track_exercise_url(track, exercise)
    assert_response :ok
  end

  test "tooltip: includes the exercise in a student's etag" do
    user = create :user
    track = create :track
    exercise = create(:practice_exercise, track:)
    user_track = create(:user_track, user:, track:)
    solution = create(:practice_solution, user:, exercise:)
    sign_in!(user)

    Tracks::ExercisesController.any_instance.expects(:stale?).with(etag: [solution, user_track, exercise]).returns(true)

    get tooltip_track_exercise_url(track, exercise)
    assert_response :ok
  end

  test "edit: is fine if there's a solution" do
    user = create :user
    track = create :track
    exercise = create :practice_exercise, track:, slug: "hello-world"

    create(:user_track, user:, track:)
    create(:practice_solution, user:, exercise:)

    sign_in!(user)

    get edit_track_exercise_url(track, exercise)
    assert_inertia_component "Tracks/Exercises/Edit"
  end

  test "edit: renders the editor's props with Inertia" do
    user = create :user
    track = create :track
    exercise = create :practice_exercise, track:, slug: "hello-world"

    create(:user_track, user:, track:)
    solution = create(:practice_solution, user:, exercise:)

    sign_in!(user)

    get edit_track_exercise_url(track, exercise)

    assert_response :ok
    assert_inertia_component "Tracks/Exercises/Edit"
    assert_equal solution.uuid, inertia.props[:solution][:uuid]
    assert_equal solution.uuid, inertia.props[:autosave][:key]
    assert_equal track.indent_size, inertia.props[:defaultSettings][:tabSize]
    assert_equal Exercism::Routes.api_solution_submissions_url(solution.uuid), inertia.props[:links][:runTests]
    assert_equal track_exercise_path(track, exercise), inertia.props[:links][:back]
    assert_nil inertia.props[:localTestRunner]
    assert_equal "Exercism", inertia.props[:meta][:title]

    # The editor fills the window, so the site header and footer are hidden by
    # CSS keyed on these body classes (see site-header.css).
    assert_select "body.namespace-tracks.controller-exercises.action-edit"
    assert_select "link[href*=editor]"
  end

  test "edit: shows a skeleton of the editor while it loads" do
    user = create :user
    track = create :track, title: "Ruby"
    exercise = create :practice_exercise, track:, slug: "hello-world", title: "Hello World"
    create(:user_track, user:, track:)
    create(:practice_solution, user:, exercise:)

    sign_in!(user)

    get edit_track_exercise_url(track, exercise)

    filenames = inertia.props[:defaultFiles].map { |file| file[:filename] }
    assert_select "#app:empty ~ .c-inertia-loader .c-editor-skeleton" do
      # Nokogiri can't parse a class that starts with --
      assert_select "[class~='--track']", text: "Ruby"
      assert_select "[class~='--exercise']", text: "Hello World"
      assert_select ".tabs .c-tab", filenames.size
      assert_select ".tabs .c-tab.selected", text: filenames.first
      assert_select "[class~='--lines'] [class~='--line']"
    end

    # The editor's skeleton takes the place of the spinner
    assert_select ".c-inertia-loader > .c-loading-suspense", count: 0
  end

  test "edit: keeps the file paths of the browser test runner's files" do
    user = create :user
    track = create :track, slug: "jq"
    exercise = create(:practice_exercise, track:, slug: "hello-world")
    create(:user_track, user:, track:)
    solution = create(:practice_solution, user:, exercise:)

    sign_in!(user)

    get edit_track_exercise_url(track, exercise)

    # Props are camelized, but these keys are file paths such as
    # .meta/config.json, which the runner looks up by name.
    expected = Solution::GenerateTestRunConfig.(solution)[:files].keys
    assert_includes expected, ".meta/config.json"
    assert_equal expected, inertia.props[:localTestRunner][:files].keys.map(&:to_s)
  end

  test "edit: makes an Inertia visit to an isolated editor a full page load" do
    user = create :user
    track = create :track, slug: "jq"
    exercise = create(:practice_exercise, track:, slug: "hello-world")
    create(:user_track, user:, track:)
    create(:practice_solution, user:, exercise:)

    sign_in!(user)

    get edit_track_exercise_url(track, exercise),
      headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }

    assert_response :conflict
    assert_equal edit_track_exercise_url(track, exercise), response.headers["X-Inertia-Location"]
  end

  test "edit: tells turbo to do a full page load" do
    user = create :user
    track = create :track
    exercise = create(:practice_exercise, track:, slug: "hello-world")

    create(:user_track, user:, track:)
    create(:practice_solution, user:, exercise:)

    sign_in!(user)

    # Cross-origin isolation is a property of the document, so the editor is
    # only isolated when the browser really navigates to it. Rendering into the
    # turbo frame would silently lose it, so a frame request must still get a
    # full document carrying the turbo-visit-control meta tag.
    get edit_track_exercise_url(track, exercise), headers: { "Turbo-Frame" => "tf-main" }

    assert_response :success

    # A full document, not the bare turbo_frame layout...
    assert_select "head"
    # ...carrying the tag that makes Turbo hand over to a real page load.
    assert_select "meta[name=?][content=?]", "turbo-visit-control", "reload"
  end

  test "edit: is cross-origin isolated on a track that runs tests in the browser" do
    user = create :user
    track = create :track, slug: "jq"
    exercise = create(:practice_exercise, track:, slug: "hello-world")
    create(:user_track, user:, track:)
    create(:practice_solution, user:, exercise:)

    sign_in!(user)

    get edit_track_exercise_url(track, exercise)

    assert_response :success
    # The kernel needs SharedArrayBuffer, which needs both. See CrossOriginIsolation.
    assert_equal "same-origin", response.headers["Cross-Origin-Opener-Policy"]
    assert_equal "require-corp", response.headers["Cross-Origin-Embedder-Policy"]
  end

  test "edit: is not cross-origin isolated on other tracks" do
    user = create :user
    track = create :track, slug: "ruby"
    exercise = create(:practice_exercise, track:, slug: "hello-world")
    create(:user_track, user:, track:)
    create(:practice_solution, user:, exercise:)

    sign_in!(user)

    get edit_track_exercise_url(track, exercise)

    assert_response :success
    # Isolation blocks cross-origin iframes, so it is only paid for where the
    # kernel needs it.
    assert_nil response.headers["Cross-Origin-Opener-Policy"]
    assert_nil response.headers["Cross-Origin-Embedder-Policy"]
  end

  test "show: still renders into the turbo frame" do
    user = create :user
    track = create :track
    create(:user_track, user:, track:)
    exercise = create(:practice_exercise, track:)

    sign_in!(user)

    get track_exercise_url(track, exercise), headers: { "Turbo-Frame" => "tf-main" }

    assert_response :success
    assert_select "turbo-frame#tf-main"
    assert_select "head", count: 0
  end

  test "edit: creates a solution if one is missing" do
    user = create :user
    track = create :track
    exercise = create :practice_exercise, track:, slug: "hello-world"

    create(:user_track, user:, track:)

    sign_in!(user)

    get edit_track_exercise_url(track, exercise)
    assert_inertia_component "Tracks/Exercises/Edit"
    assert PracticeSolution.find_by(user:, exercise:)
  end

  test "edit: redirects if exercise is locked" do
    user = create :user
    track = create :track
    exercise = create :practice_exercise, track:, slug: "hello-world"
    UserTrack.any_instance.expects(:exercise_unlocked?).with(exercise).returns(false)

    create(:user_track, user:, track:)

    sign_in!(user)

    get edit_track_exercise_url(track, exercise)
    assert_redirected_to action: :show
  end

  test "edit: redirects if track not joined" do
    user = create :user
    track = create :track
    exercise = create :practice_exercise, track:, slug: "hello-world"

    sign_in!(user)

    get edit_track_exercise_url(track, exercise)
    assert_redirected_to action: :show
  end

  test "edit: redirects if there is no test runner" do
    user = create :user
    track = create :track
    create(:user_track, user:, track:)
    exercise = create :practice_exercise, has_test_runner: false

    sign_in!(user)

    get edit_track_exercise_url(track, exercise)
    assert_redirected_to action: :no_test_runner
  end

  test "no_test_runner renders if there is no test runner" do
    user = create :user
    track = create :track
    create(:user_track, user:, track:)
    exercise = create :practice_exercise, has_test_runner: false

    sign_in!(user)

    get no_test_runner_track_exercise_url(track, exercise)
    assert_response :ok
  end

  test "no_test_runner redirects if there is a test runner" do
    user = create :user
    track = create :track
    create(:user_track, user:, track:)
    exercise = create :practice_exercise, has_test_runner: true

    sign_in!(user)

    get no_test_runner_track_exercise_url(track, exercise)
    assert_redirected_to action: :edit
  end
end
