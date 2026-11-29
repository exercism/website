class ApplicationController < ActionController::Base
  # CF-IPCountry uses these two in place of an ISO 3166-1 code, for a visitor
  # Cloudflare has no location for and for one arriving over Tor.
  UNKNOWN_COUNTRY_CODES = %w[XX T1].freeze

  extend Mandate::Memoize
  include Turbo::Redirection
  include Turbo::CustomFrameRequest
  include BodyClassConcern
  include InertiaConcern
  include UserRateLimitConcern
  include LocaleRouting
  include Devise::Controllers::Rememberable

  # The presence cookie. It tells Cloudflare, the forum's front-end and our
  # own caching that a visitor may be signed in. It carries no secret, and
  # nothing trusts its value.
  USER_ID_COOKIE = :_exercism_user_id

  # around_action :set_log_level
  before_action :store_session_variables
  around_action :switch_locale! # Before authenticate_user!, so its redirects are localised
  before_action :authenticate_user!
  before_action :rate_limit_for_user!
  before_action :ensure_onboarded!
  around_action :mark_notifications_as_read!
  before_action :set_request_context
  after_action :set_user_id_cookie
  after_action :extend_remember_cookie!
  after_action :skip_empty_session_cookie
  after_action :disable_cache_for_redirects
  after_action :set_body_class_header
  after_action :set_csp_header
  after_action :set_vary_header
  after_action :set_link_header
  after_action :updated_last_visited_on!

  # It's worth having this in case it ever gets overriden
  # by a gem, which can cause chaos with devise etc.
  protect_from_forgery with: :exception, prepend: true

  rescue_from ActionController::UnknownFormat, with: -> { head :not_acceptable }

  # An action that renders a template by name (such as `render "tracks/about"`)
  # raises MissingTemplate when someone asks for a format we have no template
  # for, such as JSON. That is a bad request, so it gets the same 406 as
  # UnknownFormat. A missing HTML template is our mistake, so it still raises.
  rescue_from ActionView::MissingTemplate do |e|
    raise e if request.format.html?

    head :not_acceptable
  end

  def process_action(*args)
    super
  rescue ActionDispatch::Http::MimeNegotiation::InvalidType,
         ActionDispatch::Http::Parameters::ParseError => e
    request.headers['Content-Type'] = 'application/json'
    render status: :bad_request, json: { errors: [e.message] }
  end

  # rubocop:disable Naming/MemoizedInstanceVariableName
  def current_user
    return super if Rails.env.production?

    # Deal with things that bullet complains should be
    # n+1'd by just loading them here.
    @__bullet_current_user ||=
      Exercism.without_bullet do
        super.tap do |u|
          u&.avatar_url
          u&.profile?
        end
      end
  end
  # rubocop:enable Naming/MemoizedInstanceVariableName

  def ensure_onboarded!
    return unless user_signed_in?
    return if current_user.onboarded?

    redirect_to user_onboarding_path
  end

  def ensure_admin!
    return if current_user&.admin?

    redirect_to admin_root_path
  end

  def ensure_maintainer!
    return if current_user&.maintainer?

    redirect_to root_path
  end

  def ensure_maintainer_admin!
    return if current_user&.maintainer_admin?

    redirect_to admin_root_path
  end

  def ensure_moderator!
    return if current_user&.moderator?

    redirect_to root_path
  end

  def ensure_iHiD! # rubocop:disable Naming/MethodName
    return true if Rails.env.development?
    return true if current_user&.id == User::IHID_USER_ID

    redirect_to root_path
  end

  def store_session_variables
    session[:course_access_code] = params[:course_access_code] if params[:course_access_code].present?
  end

  # We want to mark relevant notifications as read, but we don't
  # care about doing this before the rest of the action is run, so we
  # use a promise to kick it off async. However, we do want it to finish
  # before we send the response (which loads notifications async) so we
  # wait for the promise to finish before leaving this block.
  def mark_notifications_as_read!
    return yield if devise_controller?
    return yield unless user_signed_in?
    return yield unless request.get?
    return yield unless is_navigational_format?
    # An Inertia visit is an XHR, but it is a navigation to a page, so it
    # marks that page's notifications as read like a full page load does.
    return yield if request.xhr? && !request.inertia?

    # With code reloading on (in development), the two threads deadlock when
    # a file changes during the request: the reload waits for the request to
    # finish, the promise's executor waits for the reload, and the request
    # waits for the promise. So development marks them in the request.
    if Rails.application.config.enable_reloading
      mark_relevant_notifications_as_read!
      return yield
    end

    begin
      @marking_notifications_as_read = Concurrent::Promises.future do
        Rails.application.executor.wrap { mark_relevant_notifications_as_read! }
      end

      yield
    ensure
      @marking_notifications_as_read.value
    end
  end

  def mark_relevant_notifications_as_read!
    User::Notification::MarkRelevantAsRead.(current_user, request.path)
    User::Notification::MarkBatchAsRead.(current_user, [params[:notification_uuid]]) if params[:notification_uuid].present?
  end

  # The page's unread count must leave out the notifications this request
  # marks as read. The browser misses the broadcast that marking them sends,
  # because the new page hasn't subscribed to NotificationsChannel yet.
  def wait_for_notifications_to_be_marked_as_read!
    @marking_notifications_as_read&.value
  end
  helper_method :wait_for_notifications_to_be_marked_as_read!

  def ensure_mentor!
    return if current_user&.mentor?

    redirect_to mentoring_path
  end

  def ensure_automator!
    return if current_user&.maintainer_admin?
    return if current_user&.track_mentorships&.automator&.exists?

    redirect_to mentoring_path
  end

  def ensure_not_mentor!
    return unless current_user&.mentor?

    redirect_to mentoring_inbox_path
  end

  # Actions can opt into a long *edge* TTL by passing edge_ttl. When they do,
  # the browser TTL drops to a second, so that purging Cloudflare is
  # authoritative everywhere (purging the edge cannot purge browser caches).
  # An action that can't be purged can pass browser_ttl as well, to give the
  # browser a longer TTL. Actions that don't opt in keep the existing
  # 5-20 minute behaviour.
  def cache_public_action!(edge_ttl: nil, browser_ttl: 1)
    return if devise_controller?
    return if Rails.env.test? || Rails.env.development?
    return if user_signed_in?
    return if cookies.signed[:_exercism_user_id].present?

    if edge_ttl
      # Jitter the edge TTL by up to 10% so that, after a purge-everything,
      # millions of pages don't all expire on the same day.
      expires_in browser_ttl, public: true, "s-maxage": (edge_ttl.to_i * rand(0.9..1.0)).to_i
    else
      # Cache for some seconds lasting between 5 and 20 minutes.
      # Vary this so we don't get spikes of traffic when everything
      # expires at the same time.
      expires_in rand(300..1200), public: true
    end
  rescue StandardError
    # Don't blow up if we get here and something hasn't worked
    # as we're exiting in the tests so don't have coverage.
  end

  def stale?(etag:)
    return true if devise_controller?
    return true if Rails.env.development? || Rails.env.test?

    etag = Cache::GenerateEtag.(etag, current_user)

    # Do this AFTER we've generated the etag to catch
    # any errors that might occur in the etag generation.
    # But we don't actually want to continue here.
    return true if Rails.env.test?

    super(etag:)
  rescue StandardError
    # Don't blow up if we get here and something hasn't worked
    # as we're exiting in the tests so don't have coverage.
    true
  end

  def set_request_context
    # Analytics events copy these into their background jobs.
    Current.ip_address = request.headers['CF-Connecting-IP'].presence || request.remote_ip
    Current.user_agent = request.user_agent

    Exercism.request_context = {
      country_code: visitor_country_code,
      coordinates: visitor_coordinates
    }
  end

  # Cloudflare's "Add visitor location headers" managed transform (see
  # exercism/terraform) is what puts these headers on the request. Anything
  # reaching the origin without passing through Cloudflare has no location,
  # which is also true of local development and the test suite.
  def visitor_country_code
    code = request.headers['CF-IPCountry'].presence&.upcase
    return nil if code.nil? || UNKNOWN_COUNTRY_CODES.include?(code)

    code
  end

  def visitor_coordinates
    latitude = Float(request.headers['CF-IPLatitude'], exception: false)
    longitude = Float(request.headers['CF-IPLongitude'], exception: false)
    return nil if latitude.nil? || longitude.nil?

    [latitude, longitude]
  end

  # This is used by cloudfront to ensure that we never send
  # publically signed-out cached content to a signed-in user.
  # If this cookie is set then they should only receive privately
  # cached versions of pages.
  #
  # Once the session has gone, the cookie goes too. Otherwise the forum's
  # front-end would keep treating the visitor as signed in, and send them
  # back and forth between its pages and the login page.
  def set_user_id_cookie
    if user_signed_in?
      cookies.signed[USER_ID_COOKIE] = {
        value: current_user.id,
        domain: :all,
        expires: 10.years
      }
    else
      delete_user_id_cookie!
    end
  rescue StandardError
    # This blows some tests up that catch edge cases,
    # so I'm just rescuing to be safe.
  end

  # We only delete the cookie if the request sent it. An anonymous request
  # without it then gets no Set-Cookie header, so its response stays cacheable.
  def delete_user_id_cookie!
    return unless request.cookies.key?(USER_ID_COOKIE.to_s)

    cookies.delete(USER_ID_COOKIE, domain: :all)
  end

  # The session cookie lasts until the browser closes, and the remember-me
  # cookie lasts for Devise's remember_for from when it was set. Someone who
  # keeps using the site would still be signed out once that ran out, so we
  # set the remember-me cookie again, at most once a day, while they are active.
  def extend_remember_cookie!
    return unless user_signed_in?
    return if request.session_options[:skip]
    return unless request.cookies.key?(Rails.application.config.session_options[:key].to_s)
    return if session[:remember_extended_on] == Date.current.iso8601

    remember_me(current_user)
    session[:remember_extended_on] = Date.current.iso8601
  rescue StandardError => e
    Sentry.capture_exception(e)
  end

  # rubocop:disable Lint/PercentStringArray
  def csp_policy
    websockets = "ws://#{Rails.env.production? ? 'exercism.org' : 'local.exercism.io:3334'}"
    stripe = "https://js.stripe.com"
    captcha = %w[https://www.google.com/recaptcha/ https://www.gstatic.com/recaptcha/]
    fontawesome = "https://maxcdn.bootstrapcdn.com"
    spellchecker = "https://cdn.jsdelivr.net"
    sentry = "https://*.ingest.sentry.io"

    default = %w['self' https://exercism.org https://api.exercism.org https://assets.exercism.org]
    default << "127.0.0.1" if Rails.env.test?

    {
      default:,
      # Mux: the player fetches HLS from stream.mux.com and reports playback
      # to Mux Data at *.litix.io; hls.js feeds the video element a blob: URL.
      connect: ["'self'", websockets, spellchecker, sentry, "https://cloudflareinsights.com",
                "https://stream.mux.com", "https://*.litix.io"],
      img: %w['self' data: https://*],
      media: %w[* blob:],
      script: default + [stripe, spellchecker, *captcha,
                         "https://challenges.cloudflare.com", "https://static.cloudflareinsights.com"],
      frame: [stripe, *captcha, "https://challenges.cloudflare.com", "https://player.vimeo.com"],
      font: default + [fontawesome],
      style: default + ["'unsafe-inline'", fontawesome],
      # The JavaScript test runner runs in a Worker, whose script is served
      # from our own origin (/javascript-browser-test-runner-worker.mjs).
      worker: %w['self'],
      child: %w['none']
    }.map do |type, domains|
      "#{type}-src #{domains.join(' ')}"
    end.join("; ")
  end
  helper_method :csp_policy
  # rubocop:enable Lint/PercentStringArray

  def showing_modal? = @showing_modal
  def showing_modal! = (@showing_modal = true)
  helper_method :showing_modal?, :showing_modal!

  private
  def set_body_class_header
    response.set_header("Exercism-Body-Class", body_class)
  end

  def set_log_level
    return yield if Rails.env.development?

    begin
      return yield if devise_controller?
      return yield unless user_signed_in?
      return yield unless current_user.admin?

      ActiveRecord.verbose_query_logs = true
      Rails.logger.level = :debug

      yield
    ensure
      ActiveRecord.verbose_query_logs = false
      Rails.logger.level = :info
    end
  end

  def set_csp_header
    return unless Rails.env.production?

    response.set_header('Content-Security-Policy-Report-Only', csp_policy)
  end

  def disable_cache_for_redirects
    return unless response.redirect?
    return if response.headers["Cache-Control"] == "private, no-store"

    response.headers["Cache-Control"] = "no-store, no-cache, must-revalidate"
    response.headers["Pragma"] = "no-cache"
  end

  def set_vary_header
    response.headers["Vary"] = [response.headers["Vary"], "Accept", "Host", "Turbo-Frame"].compact.uniq.join(", ")
  end

  def set_link_header
    links = [
      LinkHeaderLink.new('website.css', rel: :preload, as: :style),
      LinkHeaderLink.new('poppins-v20-latin-regular.woff2', rel: :preload, as: :font, type: "font/woff2", crossorigin: :anonymous),
      LinkHeaderLink.new('poppins-v20-latin-600.woff2', rel: :preload, as: :font, type: "font/woff2", crossorigin: :anonymous)
    ]
    unless I18n.locale == I18n.default_locale
      %w[poppins-v20-latin-ext-regular.woff2 poppins-v20-latin-ext-600.woff2].each do |font|
        links << LinkHeaderLink.new(font, rel: :preload, as: :font, type: "font/woff2", crossorigin: :anonymous)
      end
    end
    response.set_header('Link', links.map(&:to_s).join(","))
  end
  LinkHeaderLink = Struct.new(:asset, :attrs) do
    include Propshaft::Helper
    def to_s
      url = "#{Rails.application.config.action_controller.asset_host}#{compute_asset_path(asset)}"
      "<#{url}>; #{attrs.map { |k, v| %(#{k}="#{v}") }.join('; ')}"
    end
  end

  def skip_empty_session_cookie
    return if devise_controller?
    return if controller_name == "unsubscribe"
    return unless session.empty? && flash.empty?

    request.session_options[:skip] = true
  end

  def after_sign_in_path_for(resource_or_scope)
    # Don't use the Devise method, which deletes this
    stored = session[stored_location_key_for(resource_or_scope)]

    # A location stored while signed out may carry a locale prefix, which a
    # signed-in user no longer uses.
    return super unless stored

    # A full URL can only be the forum's front-end on another port in
    # development (see User::DetermineAuthReturnLocation).
    stored.start_with?("/") ? Locale::SwapInPath.(stored, I18n.default_locale) : stored
  end

  # The first-touch attribution cookie is written by
  # app/javascript/utils/signup-attribution.ts.
  SIGNUP_ATTRIBUTION_COOKIE = :_exercism_attribution
  private_constant :SIGNUP_ATTRIBUTION_COOKIE

  def signup_attribution = User::ParseSignupAttribution.(cookies[SIGNUP_ATTRIBUTION_COOKIE])
  def clear_signup_attribution! = cookies.delete(SIGNUP_ATTRIBUTION_COOKIE)

  def updated_last_visited_on!
    return unless user_signed_in?
    return unless request.format == :html

    User::TrackSiteVisit.(current_user)
  end

  def render_template_as_json
    respond_to do |format|
      format.json do
        render json: {
          html: render_to_string(
            template: [namespace_name, controller_name, action_name].compact.join('/'),
            layout: false,
            formats: [:html]
          )
        }
      end
      format.html do
      end
    end
  end

  def render_404
    render(
      template: 'errors/not_found',
      layout: true,
      status: :not_found
    )
  end
end
