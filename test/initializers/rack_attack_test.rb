require './test/controllers/webhooks/base_test_case'

class RackAttackTest < Webhooks::BaseTestCase
  test "rate limit authorized API POST/PATCH/PUT/DELETE requests by token/route/action" do
    freeze_time do
      user_1 = create :user, reputation: 5
      user_2 = create :user, reputation: 5

      setup_user(user_2)

      # Sanity check: different token does not count against rate limit
      5.times do
        put api_user_path, params: { user: User.find(@current_user.id) }, headers: @headers, as: :json
        assert_response :success
      end

      logout
      setup_user(user_1)

      # Sanity check: different path does not count against limit
      5.times do
        post api_parse_markdown_path, params: { markdown: "*Hello*" }, headers: @headers, as: :json
        assert_response :success
      end

      # Sanity check: different HTTP method does not count against limit
      5.times do
        patch api_user_path, params: { user: User.find(@current_user.id) }, headers: @headers, as: :json
        assert_response :success
      end

      # Sanity check: response not rate limited while not exceeding limit
      5.times do
        put api_user_path, params: { user: User.find(@current_user.id) }, headers: @headers, as: :json
        assert_response :success
      end

      # Exceeding rate limit returns too_many_requests response
      put api_user_path, params: { user: User.find(@current_user.id) }, headers: @headers, as: :json
      assert_response :too_many_requests
    end
  end

  test "analytics events allow 30 requests a minute" do
    freeze_time do
      setup_user
      Analytics::TrackBrowserEvent.stubs(:call).returns(true)

      30.times do
        post api_events_path, params: { event: "checkout_submitted" }, headers: @headers, as: :json
        assert_response :no_content
      end

      post api_events_path, params: { event: "checkout_submitted" }, headers: @headers, as: :json
      assert_response :too_many_requests
    end
  end

  test "one-click unsubscribes allow 20 requests a minute per token" do
    freeze_time do
      token = create(:user).communication_preferences.token
      ips = (1..21).map { |i| "1.2.4.#{i}" }.each

      assert_limit 20 do
        post api_unsubscribe_path(token:, key: :receive_product_updates), headers: crawler_headers(ips.next)
      end

      post api_unsubscribe_path(token: "another-token", key: :receive_product_updates), headers: crawler_headers("1.2.4.99")
      refute_equal 429, response.status
    end
  end

  test "one-click unsubscribes allow 100 requests a minute per IP" do
    freeze_time do
      tokens = (1..101).map { |i| "token-#{i}" }.each

      assert_limit 100 do
        post api_unsubscribe_path(token: tokens.next, key: :receive_product_updates), headers: crawler_headers("1.2.5.1")
      end
    end
  end

  test "the forum's composer preview allows 120 requests a minute" do
    freeze_time do
      setup_user

      120.times do
        post api_forum_markdown_preview_path, params: { content_markdown: "x" }, headers: @headers, as: :json
        assert_response :ok
      end

      post api_forum_markdown_preview_path, params: { content_markdown: "x" }, headers: @headers, as: :json
      assert_response :too_many_requests
    end
  end

  test "a conversation's reading saves allow 60 requests a minute" do
    freeze_time do
      setup_user

      assert_limit(60) { patch api_conversation_reading_path(0), headers: @headers, as: :json }
    end
  end

  test "a conversation's other writes allow 20 requests a minute" do
    freeze_time do
      setup_user

      assert_limit(20) { delete api_conversation_message_path(0, 0), headers: @headers, as: :json }
    end
  end

  test "the forum's track exercises allow 60 requests a minute for each IP address, signed in or not" do
    freeze_time do
      track = create :track, :random_slug

      60.times do
        get api_forum_track_exercises_path(track.slug), as: :json
        assert_response :ok
      end

      get api_forum_track_exercises_path(track.slug), as: :json
      assert_response :too_many_requests
    end
  end

  test "the forum's deletes and resolution changes allow 10 requests a minute" do
    freeze_time do
      setup_user

      10.times do
        delete api_forum_post_path(0), headers: @headers, as: :json
        assert_response :not_found
      end

      10.times do
        patch api_forum_thread_resolution_path(0), headers: @headers, as: :json
        assert_response :not_found
      end

      patch api_forum_thread_resolution_path(0), headers: @headers, as: :json
      assert_response :too_many_requests
    end
  end

  test "the forum's endpoints have no per-token limit for moderators" do
    freeze_time do
      setup_user create(:user, roles: [:moderator])

      12.times do
        delete api_forum_post_path(0), headers: @headers, as: :json
        assert_response :not_found
      end
    end
  end

  test "finds whether a forum request comes from a moderator in one query" do
    moderator = create :user, roles: [:moderator]
    token = create(:user_auth_token, user: moderator).token
    student_token = create(:user_auth_token).token
    request_for = lambda do |auth_token|
      Rack::Attack::Request.new(Rack::MockRequest.env_for(api_forum_post_path(0), method: :delete,
        "HTTP_AUTHORIZATION" => "Bearer #{auth_token}"))
    end

    assert_queries_count(1) { assert request_for.(token).forum_moderator? }
    refute request_for.(student_token).forum_moderator?
    refute request_for.("unknown").forum_moderator?
  end

  test "moderators are still limited outside the forum" do
    freeze_time do
      setup_user create(:user, roles: [:moderator], reputation: 5)

      # Moderators are super trusted, so their limit is raised, but not lifted
      (5 * User::DetermineRateLimitMultiplier::SUPER_TRUSTED).times do
        put api_user_path, params: { user: User.find(@current_user.id) }, headers: @headers, as: :json
        assert_response :success
      end

      put api_user_path, params: { user: User.find(@current_user.id) }, headers: @headers, as: :json
      assert_response :too_many_requests
    end
  end

  test "rate limit uses route, not path for throttling" do
    freeze_time do
      user = create :user
      track = create :track
      create(:user_track, track:, user:)

      setup_user(user)

      # Call the same route with different parameters,
      # which leads to a different URL path
      5.times do
        solution = create(:practice_solution, user:, track:)
        create(:iteration, solution:)

        patch complete_api_solution_path(solution.uuid), headers: @headers, as: :json

        assert_response :success
      end

      # Exceeding rate limit returns too_many_requests response
      solution = create(:practice_solution, user:, track:)
      create(:iteration, solution:)

      patch complete_api_solution_path(solution.uuid), headers: @headers, as: :json

      assert_response :too_many_requests
    end
  end

  test "don't rate limit authorized API GET requests" do
    setup_user

    50.times do
      get api_tracks_path, headers: @headers
      assert_response :ok
    end
  end

  test "don't rate limit unauthorized API GET requests" do
    logout

    50.times do
      get api_tracks_path
      assert_response :ok
    end
  end

  test "don't rate limit unauthorized non-API GET requests" do
    logout

    50.times do
      get tracks_path
      assert_response :ok
    end
  end

  test "don't rate limit unauthorized non-API POST/PATCH/PUT/DELETE requests" do
    logout

    payload = {
      action: 'added',
      member: {
        login: 'member12'
      },
      team: {
        name: 'reviewers'
      },
      organization: {
        login: 'exercism'
      }
    }

    50.times do
      post webhooks_membership_updates_path, headers: headers(payload), as: :json, params: payload
      assert_response :success
    end
  end

  test "rate limit resets each minute" do
    user = create :user, reputation: 5

    setup_user(user)

    beginning_of_minute = Time.current.beginning_of_minute

    # First five requests are successful as they don't exceed the throttling limit
    [1, 5, 13, 22, 28].each do |seconds_passed|
      travel_to beginning_of_minute + seconds_passed.seconds do
        put api_user_path, params: { user: @current_user }, headers: @headers, as: :json
        assert_response :success
      end
    end

    # Hit rate limit for requests within the same minute that exceed the throttling limit
    [33, 44, 59].each do |seconds_passed|
      travel_to beginning_of_minute + seconds_passed.seconds do
        put api_user_path, params: { user: @current_user }, headers: @headers, as: :json
        assert_response :too_many_requests
      end
    end

    # Rate limit resets at 1 minute
    travel_to beginning_of_minute + 1.minute do
      5.times do
        put api_user_path, params: { user: @current_user }, headers: @headers, as: :json
        assert_response :success
      end
    end
  end

  test "retry-after header is returned when rate limit is reached" do
    travel_to Time.current.beginning_of_minute + 18.seconds do
      setup_user

      6.times do
        put api_user_path, params: { user: @current_user }, headers: @headers, as: :json
      end

      assert_response :too_many_requests
      assert_includes response.get_header("Retry-After"), "42" # 42 is number of secs remaining this minute
    end
  end

  test "routed_to returns nil rather than raising when the route cannot be resolved" do
    # recognize_path raises RoutingError for unknown paths, but it can also
    # raise other things - NoMethodError for paths mounted outside the router,
    # or anything at all from a route constraint. None of them should escape
    # into the middleware stack and 500 the request.
    [ActionController::RoutingError, NoMethodError, RuntimeError].each do |error_class|
      Rails.application.routes.stubs(:recognize_path).raises(error_class, "boom")

      request = Rack::Attack::Request.new(Rack::MockRequest.env_for("/anything"))
      assert_nil request.routed_to
    end
  end

  test "sidekiq is not blocked" do
    user = create :user, :admin
    setup_user(user)

    50.times do
      get sidekiq_web_path
      assert_response :redirect
    end
  end

  test "unauthenticated exercise page requests under the limit are not throttled" do
    create :practice_exercise
    ip = "1.2.3.4"

    freeze_time do
      fill_crawl_throttle(ip, 499)

      get "/tracks/ruby/exercises/bob", headers: crawler_headers(ip)
      assert_response :ok
    end
  end

  test "unauthenticated exercise page requests over the limit are throttled" do
    create :practice_exercise
    ip = "1.2.3.5"

    freeze_time do
      fill_crawl_throttle(ip, 500)

      get "/tracks/ruby/exercises/bob", headers: crawler_headers(ip)
      assert_response :too_many_requests
    end
  end

  test "unauthenticated submission files requests over the limit are throttled" do
    solution = create :practice_solution
    submission = create(:submission, solution:)
    ip = "1.2.3.6"

    freeze_time do
      fill_crawl_throttle(ip, 500)

      get api_solution_submission_files_path(solution.uuid, submission.uuid), headers: crawler_headers(ip)
      assert_response :too_many_requests
    end
  end

  test "unauthenticated profile solutions requests over the limit are throttled" do
    profile_user = create(:user_profile).user
    ip = "1.2.3.20"

    freeze_time do
      fill_crawl_throttle(ip, 500)

      get api_profile_solutions_path(profile_user), headers: crawler_headers(ip)
      assert_response :too_many_requests
    end
  end

  # Enumerating the handle space mostly produces 404s. Rack::Attack is
  # middleware, so it counts the request before the app decides the profile
  # doesn't exist — which is the whole point here, since a miss is exactly what
  # a crawler walking usernames generates.
  test "profile solutions requests for handles that do not exist still count towards the crawl throttle" do
    ip = "1.2.3.21"

    freeze_time do
      fill_crawl_throttle(ip, 500)

      get api_profile_solutions_path("no-such-handle"), headers: crawler_headers(ip)
      assert_response :too_many_requests
    end
  end

  test "requests with a signed user ID cookie are not throttled by the crawl throttle" do
    create :practice_exercise
    ip = "1.2.3.7"

    freeze_time do
      fill_crawl_throttle(ip, 500)

      cookies[:_exercism_user_id] = signed_user_id_cookie(123)
      get "/tracks/ruby/exercises/bob", headers: crawler_headers(ip)
      assert_response :ok
    end
  end

  test "requests with a forged user ID cookie are throttled by the crawl throttle" do
    create :practice_exercise
    ip = "1.2.3.14"

    freeze_time do
      fill_crawl_throttle(ip, 500)

      cookies[:_exercism_user_id] = "123"
      get "/tracks/ruby/exercises/bob", headers: crawler_headers(ip)
      assert_response :too_many_requests
    end
  end

  test "verified search engines are safelisted from the crawl throttle" do
    create :practice_exercise
    ip = "1.2.3.8"

    freeze_time do
      fill_crawl_throttle(ip, 500)

      get "/tracks/ruby/exercises/bob", headers: crawler_headers(ip).merge('HTTP_X_SEARCH_ENGINE' => 'true')
      assert_response :ok
    end
  end

  test "unverified search engine header does not bypass the crawl throttle" do
    create :practice_exercise
    ip = "1.2.3.9"

    freeze_time do
      fill_crawl_throttle(ip, 500)

      get "/tracks/ruby/exercises/bob", headers: crawler_headers(ip).merge('HTTP_X_SEARCH_ENGINE' => 'false')
      assert_response :too_many_requests
    end
  end

  test "other paths are unaffected by the crawl throttle" do
    create :track
    ip = "1.2.3.10"

    freeze_time do
      fill_crawl_throttle(ip, 500)

      get tracks_path, headers: crawler_headers(ip)
      assert_response :ok
    end
  end

  test "the crawl throttle is keyed on CF-Connecting-IP, not the connecting address" do
    create :practice_exercise

    freeze_time do
      fill_crawl_throttle("1.2.3.11", 500)

      # A different real client behind the same Cloudflare PoP is unaffected
      get "/tracks/ruby/exercises/bob", headers: crawler_headers("1.2.3.12")
      assert_response :ok
    end
  end

  test "throttle_key uses CF-Connecting-IP and falls back to ip" do
    env = { "REMOTE_ADDR" => "10.0.0.1", "HTTP_X_FORWARDED_FOR" => "10.0.0.2", "PATH_INFO" => "/api/v2/markdown/parse" }
    key = lambda do |cf_ip|
      env_with_cf = cf_ip ? env.merge("HTTP_CF_CONNECTING_IP" => cf_ip) : env
      Rack::Attack::Request.new(Rack::MockRequest.env_for("/api/v2/markdown/parse", env_with_cf.merge(method: "POST"))).throttle_key
    end

    assert_includes key.("1.2.3.4"), "1.2.3.4"
    refute_equal key.("1.2.3.4"), key.("1.2.3.5")

    request = Rack::Attack::Request.new(Rack::MockRequest.env_for("/", env))
    assert_equal request.ip, request.client_ip
    assert_includes key.(nil), request.ip
  end

  test "normalised_path treats repeated slashes as one" do
    env = Rack::MockRequest.env_for("/")
    env["PATH_INFO"] = "//api//v2/solutions"
    request = Rack::Attack::Request.new(env)

    assert_equal "/api/v2/solutions", request.normalised_path
  end

  test "exercise page requests with repeated slashes count towards the crawl throttle" do
    create :practice_exercise
    ip = "1.2.3.13"

    freeze_time do
      fill_crawl_throttle(ip, 500)

      get "/tracks/ruby/exercises/bob",
        headers: crawler_headers(ip),
        env: { "PATH_INFO" => "//tracks/ruby/exercises/bob" }
      assert_response :too_many_requests
    end
  end

  test "API requests with repeated slashes are rate limited" do
    freeze_time do
      setup_user(create(:user, reputation: 5))
      path = "/#{api_user_path}"

      5.times do
        put api_user_path, params: { user: User.find(@current_user.id) }, headers: @headers, as: :json, env: { "PATH_INFO" => path }
        assert_response :success
      end

      put api_user_path, params: { user: User.find(@current_user.id) }, headers: @headers, as: :json, env: { "PATH_INFO" => path }
      assert_response :too_many_requests
    end
  end

  test "trusted users with an API token get twice the API write limit" do
    freeze_time do
      setup_user(create(:user, moderation_status: :approved))

      assert_api_write_limit 10, headers: @headers
    end
  end

  test "supermentors, moderators and maintainers with an API token get five times the API write limit" do
    %i[supermentor moderator maintainer].each do |role|
      Rack::Attack.reset!

      freeze_time do
        setup_user(create(:user, roles: [role]))

        assert_api_write_limit 25, headers: @headers
      end
    end
  end

  test "trusted users signed in through the session get twice the API write limit" do
    freeze_time do
      user = create :user, moderation_status: :approved
      user.confirm
      sign_in user

      assert_api_write_limit 10
    end
  end

  test "a forged user ID cookie gets no higher API write limit" do
    trusted_user = create :user, roles: [:moderator]

    freeze_time do
      assert_api_write_limit 5, headers: { 'HTTP_COOKIE' => "_exercism_user_id=#{trusted_user.id}" }
    end
  end

  test "an unknown API token gets no higher API write limit" do
    create :user, roles: [:moderator]

    freeze_time do
      assert_api_write_limit 5, headers: { 'Authorization' => "Bearer not-a-real-token" }
    end
  end

  test "an unknown API token is looked up at most once a minute" do
    user_id = lambda do
      env = Rack::MockRequest.env_for("/api/v2/user", "HTTP_AUTHORIZATION" => "Bearer not-a-real-token")
      Rack::Attack::Request.new(env).user_id
    end

    # Turn off the query cache, so that every lookup reaches the database.
    ActiveRecord::Base.uncached do
      freeze_time do
        assert_queries_match(/FROM "user_auth_tokens"/, count: 1) do
          3.times { assert_nil user_id.() }
        end

        travel 61.seconds

        assert_queries_match(/FROM "user_auth_tokens"/, count: 1) do
          assert_nil user_id.()
        end
      end
    end
  end

  test "a known API token's user is cached" do
    auth_token = create :user_auth_token
    user_id = lambda do
      env = Rack::MockRequest.env_for("/api/v2/user", "HTTP_AUTHORIZATION" => "Bearer #{auth_token.token}")
      Rack::Attack::Request.new(env).user_id
    end

    # Turn off the query cache, so that every lookup reaches the database.
    ActiveRecord::Base.uncached do
      freeze_time do
        assert_queries_match(/FROM "user_auth_tokens"/, count: 1) do
          3.times { assert_equal auth_token.user_id, user_id.() }
        end

        travel 61.seconds

        assert_no_queries_match(/FROM "user_auth_tokens"/) do
          assert_equal auth_token.user_id, user_id.()
        end
      end
    end
  end

  test "two signed-in users on one IP have separate counts" do
    freeze_time do
      ip_headers = crawler_headers("1.2.3.30")
      setup_user
      user_1_headers = @headers.merge(ip_headers)
      setup_user
      user_2_headers = @headers.merge(ip_headers)

      5.times { put api_user_path, params: { user: {} }, headers: user_1_headers, as: :json }
      refute_equal 429, response.status

      assert_api_write_limit 5, headers: user_2_headers
    end
  end

  test "one user on two IPs shares a count" do
    freeze_time do
      setup_user

      5.times { put api_user_path, params: { user: {} }, headers: @headers.merge(crawler_headers("1.2.3.31")), as: :json }
      refute_equal 429, response.status

      put api_user_path, params: { user: {} }, headers: @headers.merge(crawler_headers("1.2.3.32")), as: :json
      assert_response :too_many_requests
    end
  end

  test "signed-out requests are counted per IP" do
    freeze_time do
      5.times { put api_user_path, params: { user: {} }, headers: crawler_headers("1.2.3.33"), as: :json }
      refute_equal 429, response.status

      assert_api_write_limit 5, headers: crawler_headers("1.2.3.34")
    end
  end

  test "throttle_key uses the user if there is one, and the IP otherwise" do
    auth_token = create :user_auth_token
    key = lambda do |token|
      headers = { "HTTP_CF_CONNECTING_IP" => "1.2.3.35", method: "PUT" }
      headers["HTTP_AUTHORIZATION"] = "Bearer #{token}" if token
      Rack::Attack::Request.new(Rack::MockRequest.env_for("/api/v2/user", headers)).throttle_key
    end

    assert key.(auth_token.token).ends_with?("|user:#{auth_token.user_id}")
    assert key.(nil).ends_with?("|1.2.3.35")
    assert key.("not-a-real-token").ends_with?("|1.2.3.35")
  end

  test "trusted users get twice the solution files limit and super-trusted users five times" do
    { create(:user) => 20, create(:user, moderation_status: :approved) => 40,
      create(:user, roles: [:moderator]) => 100 }.each do |user, limit|
      # Start a new session, so the app doesn't keep the previous user signed in.
      reset!

      freeze_time do
        setup_user(user)

        assert_limit(limit) { get "/api/v1/solutions/unknown/files/foo.rb", headers: @headers }
      end
    end
  end

  test "trusted users get twice the export limit and super-trusted users five times" do
    { create(:user) => 10, create(:user, moderation_status: :approved) => 20,
      create(:user, roles: [:maintainer]) => 50 }.each do |user, limit|
      # Start a new session, so the app doesn't keep the previous user signed in.
      reset!

      freeze_time do
        setup_user(user)

        assert_limit(limit) { get api_track_exercise_export_solutions_path("unknown", "leap"), headers: @headers, as: :json }
      end
    end
  end

  def assert_limit(limit, &request)
    limit.times do |i|
      yield
      refute_equal 429, response.status, "Request #{i + 1} of #{limit}"
    end

    yield
    assert_response :too_many_requests
  end

  def assert_api_write_limit(limit, headers: {})
    limit.times do
      put api_user_path, params: { user: {} }, headers:, as: :json
      refute_equal 429, response.status
    end

    put api_user_path, params: { user: {} }, headers:, as: :json
    assert_response :too_many_requests
  end

  # This signs the value the way ApplicationController#set_user_id_cookie does.
  def signed_user_id_cookie(user_id)
    jar = ActionDispatch::TestRequest.create.cookie_jar
    jar.signed[:_exercism_user_id] = user_id
    jar[:_exercism_user_id]
  end

  def crawler_headers(ip)
    { 'HTTP_CF_CONNECTING_IP' => ip }
  end

  def fill_crawl_throttle(ip, count)
    key = "Unauthenticated crawling of expensive endpoints:unauthenticated-crawl|#{ip}"
    count.times { Rack::Attack.cache.count(key, 1.day) }
  end

  def setup_user(user = nil)
    @current_user = user || create(:user)
    @current_user.confirm

    auth_token = create :user_auth_token, user: @current_user
    @headers = { 'Authorization' => "Bearer #{auth_token.token}" }
  end
end
