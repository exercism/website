require "test_helper"

class Admin::ExperimentalEditorsControllerTest < ActionDispatch::IntegrationTest
  test "index - redirects non maintainers" do
    create :track, slug: "jq"
    sign_in!(create(:user))

    get admin_experimental_editors_path
    assert_redirected_to root_path
  end

  test "index - shows for maintainer" do
    create :track, slug: "jq"
    sign_in!(create(:user, :maintainer))

    get admin_experimental_editors_path
    assert_response :ok
  end

  test "show - is cross-origin isolated" do
    track = create :track, slug: "jq"
    create(:practice_exercise, track:, slug: "hello-world")
    sign_in!(create(:user, :maintainer))

    get admin_experimental_editor_path("jq", "hello-world")

    # The kernel needs SharedArrayBuffer, which needs both of these headers.
    # See CrossOriginIsolation.
    assert_equal "same-origin", response.headers["Cross-Origin-Opener-Policy"]
    assert_equal "require-corp", response.headers["Cross-Origin-Embedder-Policy"]
  end

  test "show - refuses a track without a client-side test runner" do
    track = create :track, slug: "ruby"
    create(:practice_exercise, track:, slug: "hello-world")
    sign_in!(create(:user, :maintainer))

    assert_raises ActiveRecord::RecordNotFound do
      get admin_experimental_editor_path("ruby", "hello-world")
    end
  end

  test "show - joins the track so a solution can be created" do
    track = create :track, slug: "jq"
    create(:practice_exercise, track:, slug: "hello-world")
    user = create :user, :maintainer
    sign_in!(user)

    get admin_experimental_editor_path("jq", "hello-world")

    assert_response :ok
    assert UserTrack.exists?(user:, track:)
  end

  test "show - redirects with a message if the exercise is locked" do
    track = create :track, slug: "jq"
    exercise = create(:practice_exercise, track:, slug: "bob")
    user = create :user, :maintainer
    sign_in!(user)
    UserTrack.any_instance.stubs(:exercise_unlocked?).with(exercise).returns(false)

    get admin_experimental_editor_path("jq", "bob")

    assert_redirected_to admin_experimental_editors_path
    assert_match "locked", flash[:alert]
    refute Solution.exists?(user:, exercise:)
  end

  test "show - renders the experimental editor with Inertia" do
    track = create :track, slug: "jq"
    create(:practice_exercise, track:, slug: "hello-world")
    user = create :user, :maintainer
    sign_in!(user)

    get admin_experimental_editor_path("jq", "hello-world")

    assert_response :ok
    assert_inertia_component "Tracks/Exercises/Edit"
    solution = Solution.find_by!(user:)
    assert_equal solution.uuid, inertia.props[:solution][:uuid]
    assert inertia.props[:experimental]
    assert_select "link[href*=editor]"
    assert_select "#site-header", count: 0
    assert_select "#site-footer", count: 0
  end

  test "show - renders a skeleton of the editor on the server" do
    # The test environment has no SSR bundle or server (see inertia_ssr_test.rb)
    InertiaRails::Configuration.any_instance.stubs(:ssr_bundle).returns(nil)
    stub_request(:post, "http://localhost:13714/render").to_return(
      body: { head: [], body: '<div data-server-rendered="true" id="app">Editor skeleton</div>' }.to_json
    )

    track = create :track, slug: "jq"
    create(:practice_exercise, track:, slug: "hello-world")
    sign_in!(create(:user, :maintainer))

    get admin_experimental_editor_path("jq", "hello-world")

    assert_requested(:post, "http://localhost:13714/render") do |request|
      JSON.parse(request.body)["component"] == "Tracks/Exercises/Edit"
    end
    assert_includes response.body, "Editor skeleton"
    assert_select ".c-inertia-loader", count: 0
  end

  test "show - keeps the file paths of the browser test runner's files" do
    track = create :track, slug: "jq"
    create(:practice_exercise, track:, slug: "hello-world")
    user = create :user, :maintainer
    sign_in!(user)

    get admin_experimental_editor_path("jq", "hello-world")

    # Props are camelized, but these keys are file paths such as
    # .meta/config.json, which the runner looks up by name.
    solution = Solution.find_by!(user:)
    expected = Solution::GenerateTestRunConfig.(solution, experimental: true)[:files].keys
    assert_includes expected, ".meta/config.json"
    assert_equal expected, inertia.props[:localTestRunner][:files].keys.map(&:to_s)
  end

  test "show - makes an Inertia visit a full page load" do
    track = create :track, slug: "jq"
    create(:practice_exercise, track:, slug: "hello-world")
    sign_in!(create(:user, :maintainer))

    get admin_experimental_editor_path("jq", "hello-world"),
      headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }

    assert_response :conflict
    assert_equal admin_experimental_editor_url("jq", "hello-world"), response.headers["X-Inertia-Location"]
  end
end
