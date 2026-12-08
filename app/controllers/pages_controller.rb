class PagesController < ApplicationController
  skip_before_action :authenticate_user!
  # Rails raises InvalidCrossOriginRequest for any non-XHR GET that responds
  # with a JavaScript content type, whatever its origin. The JavaScript test
  # runner's worker script is not loaded by an XHR, so serving it trips that check.
  protect_from_forgery except: %i[javascript_browser_test_runner_worker]

  before_action :cache_public_action!, only: %i[index]

  # Catalogs are cached for a year, at the edge and in every browser, so any
  # header on them is frozen at first fetch. The CSP, Link preloads, body class
  # and Vary are page concerns, and Vary just fragments the cache.
  skip_after_action :set_csp_header, :set_link_header, :set_body_class_header, :set_vary_header,
    only: %i[frontend_catalog]

  def index
    return redirect_to dashboard_path if user_signed_in?

    @num_tracks = Track.num_active
    return unless stale?(etag: [@num_tracks, 1])

    @tracks = Track.active.order(num_students: :desc).limit(12).to_a

    @showcase_exercises = [
      { slug: "allergies", num_tracks: 40 },
      { slug: "queen-attack", num_tracks: 60 },
      { slug: "zebra-puzzle", num_tracks: 70 }
    ]
  end

  def health_check
    user = User.find(User::SYSTEM_USER_ID)

    render json: {
      ruok: true,
      sanity_data: {
        user: user.handle
      }
    }
  end

  def supporter_gobridge
    @blog_posts = BlogPost.where(slug: 'exercism-is-the-official-go-mentoring-platform')
  end

  def ihid
    expires_in 10, public: true unless user_signed_in?
    stale = stale?(etag: "foo")
    Rails.logger.unknown "|| iHiD: User: #{current_user&.id}, Stale: #{stale}, Time: #{Time.current.to_f}, IP: #{request.remote_ip}, Params: #{params.permit!.to_h}" # rubocop:disable Layout/LineLength
    render json: { "Hello": "iHiD" } if stale
  end

  # A page keeps asking for the catalog version it was rendered with, and old pages
  # are still around (restored tabs, Cloudflare's cached copies), so the current
  # version is served from the checkout and earlier ones from S3.
  def frontend_catalog
    locale = params[:catalog_locale]
    return head :not_found unless I18n.available_locales.include?(locale&.to_sym)

    current = current_frontend_catalog(locale)
    json = requested_frontend_catalog(locale, current)
    return redirect_to_current_frontend_catalog(locale, current) unless json

    scope = user_signed_in? || cookies.signed[:_exercism_user_id].present? ? "private" : "public"
    response.set_header("Cache-Control", "#{scope}, max-age=31536000, immutable")
    send_data json, type: "application/json", disposition: :inline
  end

  def javascript_browser_test_runner_worker
    base_path = Rails.root.join('node_modules', '@exercism', 'javascript-browser-test-runner')
    # extract version from the installed package.json file
    pkg_path = base_path.join('package.json')
    version = File.exist?(pkg_path) ? JSON.parse(File.read(pkg_path))['version'] : 'dev'

    return unless stale?(etag: version)

    file_path = base_path.join('output', 'javascript-browser-test-runner-worker.mjs')

    render file: file_path, content_type: 'application/javascript'
  end

  private
  def requested_frontend_catalog(locale, current)
    return current if current && TranslationRepo.catalog_hash(current) == params[:hash]

    TranslationRepo::RetrieveStoredFrontendCatalog.(locale, params[:hash])
  end

  def current_frontend_catalog(locale)
    File.binread(TranslationRepo.frontend_catalog_path(locale))
  rescue Errno::ENOENT
    nil
  end

  # With no copy of the requested version, the current catalog is the best we have,
  # as catalogs only grow. The target comes from the file itself, so it can't loop.
  def redirect_to_current_frontend_catalog(locale, current)
    return head :not_found unless current

    redirect_to "/i18n/#{locale}/frontend-#{TranslationRepo.catalog_hash(current)}.json", status: :found
  end
end
