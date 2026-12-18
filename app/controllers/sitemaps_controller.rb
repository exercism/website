class SitemapsController < ApplicationController
  SITEMAP_XMLNS = "http://www.sitemaps.org/schemas/sitemap/0.9".freeze
  private_constant :SITEMAP_XMLNS

  skip_before_action :authenticate_user!
  # Before the caching, so that the 404 isn't cached once the forum opens.
  before_action :ensure_forum_enabled!, only: %i[forum forum_threads]
  before_action :cache_sitemap!, except: [:robots_txt]
  before_action :cache_robots_txt!, only: [:robots_txt]

  around_action do |_, action|
    ActiveRecord::Base.transaction(isolation: Exercism::READ_COMMITTED) do
      action.()
    end
  end

  # The auth pages carry a per-page auth_return_to, so every public page
  # links to its own sign-in URL. Crawlers were fetching tens of thousands
  # of these a day, so they are disallowed in every locale.
  #
  # Each render of an advert links to a redirect with its own impression
  # uuid, so crawlers find an endless supply of new advert URLs. The advert
  # routes have no locale prefix, so one line covers them.
  #
  # Community solutions are a student's code with translated chrome around
  # it, so every locale's copy reads the same. Crawlers were fetching each one
  # once per served locale, the largest share of our origin traffic. The pages
  # declare their English URL as canonical (see MetaTagsHelper), and this keeps
  # crawlers off the locale copies. The pattern needs a segment before /tracks/,
  # so the English URLs stay crawlable. It covers each solution and the index.
  #
  # The forum is the same: its posts aren't translated, and its pages declare
  # their English URL as canonical (see Inertia::Forum::Page). A wildcard
  # would also match an English thread with "forum" in its URL, so each
  # locale gets its own line.
  def robots_txt
    render plain: <<~ROBOTS
      User-agent: *
      Disallow: /users/
      Disallow: /*/users/
      Disallow: /*/tracks/*/exercises/*/solutions
      Disallow: /adverts/
      #{forum_locale_disallows}
      Allow: /

      Sitemap: #{sitemap_url(format: :xml)}
    ROBOTS
  end

  def index
    locs = [sitemap_general_url(format: :xml), sitemap_profiles_url(format: :xml)]
    Track.active.order('num_concepts DESC, num_exercises DESC').each do |track|
      locs << sitemap_track_url(track, format: :xml)
    end
    if Site::Settings.forum_enabled?
      locs << sitemap_forum_url(format: :xml)
      (1..Forum::Thread::RetrieveForSitemap.num_sitemaps).each do |page|
        locs << sitemap_forum_threads_url(page, format: :xml)
      end
    end

    xml = +%(<?xml version="1.0" encoding="UTF-8"?>\n<sitemapindex xmlns="#{SITEMAP_XMLNS}">\n)
    locs.each { |loc| xml << "  <sitemap>\n    <loc>#{xml_text(loc)}</loc>\n  </sitemap>\n" }
    xml << "</sitemapindex>\n"
    render xml:
  end

  def general
    pages = [
      [root_url, Date.new(2022, 3, 1), :monthly, 1],
      [tracks_url, Track.maximum(:updated_at), :monthly, 1],
      [docs_url, Date.new(2022, 3, 1), :monthly, 0.95],

      [about_url, Date.new(2022, 3, 1), :monthly, 0.95],
      [team_about_url, Date.new(2022, 3, 1), :monthly, 0.9],
      [hiring_about_url, Date.new(2022, 3, 1), :monthly, 0.7],
      [about_partners_url, Date.new(2022, 3, 1), :monthly, 0.9],
      [individual_supporters_about_url, Date.new(2022, 3, 1), :monthly, 0.9],

      [contributing_root_url, Date.new(2022, 3, 1), :monthly, 0.9],
      [contributing_tasks_url, Date.new(2022, 3, 1), :daily, 0.7],
      [contributing_contributors_url, Date.new(2022, 3, 1), :daily, 0.7],
      [mentoring_url, Date.new(2022, 3, 1), :monthly, 0.9],
      [donate_url, Date.new(2022, 3, 1), :monthly, 0.9],

      [blog_posts_url, BlogPost.published.maximum(:updated_at), :monthly, 0.95]
    ]

    BlogPost.published.ordered_by_recency.each do |blog_post|
      pages << [blog_post_url(blog_post), blog_post.updated_at, :monthly, 0.75]
    end

    Document.where(track: nil).find_each do |doc|
      pages << [doc_url(doc.section, doc.slug), doc.updated_at, :monthly, 0.75]
    end

    render xml: pages_to_xml(pages)
  end

  def profiles
    pages = []
    User::Profile.joins(:user).where('users.reputation >= 200').includes(:user).find_each do |profile|
      user = profile.user

      priority = 0 + [0.75, user.reputation / 10_000.0].min
      pages << [profile_url(user), user.updated_at, :monthly, priority]
      # pages << [solutions_profile_url(user), user.updated_at, :monthly, priority - 0.01] if profile.solutions_tab?
      pages << [testimonials_profile_url(user), user.updated_at, :monthly, priority - 0.01] if profile.testimonials_tab?
      # pages << [contributions_profile_url(user), user.updated_at, :monthly, priority - 0.01] if profile.contributions_tab?
    end

    render xml: pages_to_xml(pages)
  end

  def track
    track = Track.find(params[:track_id])
    pages = []
    pages << [track_url(track), track.updated_at, :monthly, 0.9]
    pages << [track_concepts_url(track), track.updated_at, :monthly, 0.85] if track.course?
    pages << [track_exercises_url(track), track.updated_at, :monthly, 0.85]

    if track.course?
      track.concepts.not_wip.each do |concept|
        pages << [track_concept_url(track, concept), concept.updated_at, :monthly, 0.8]
      end
    end

    pages << [track_docs_url(track.slug), track.updated_at, :monthly, 0.8]
    track.documents.each do |doc|
      pages << [track_doc_url(track.slug, doc.slug), doc.updated_at, :monthly, 0.75]
    end

    track.exercises.active.each do |exercise|
      pages << [track_exercise_url(track, exercise), exercise.updated_at, :monthly, 0.75]
      pages << [track_exercise_solutions_url(track, exercise), Time.zone.today, :daily, 0.7]

      # We already have the track and exercise in hand, so build the URL directly
      # rather than going via published_solution_url, which would reload both per solution.
      exercise.solutions.published.where('num_stars > 0').
        order(num_stars: :desc).limit(100).
        joins(:user).pluck(:num_stars, :updated_at, 'users.handle').each do |num_stars, updated_at, handle|
        priority = 0.5 + [0.1, num_stars / 100.0].min
        url = Exercism::Routes.track_exercise_solution_url(track.slug, exercise.slug, handle)
        pages << [url, updated_at, :monthly, priority]
      end

      if exercise.has_approaches? # rubocop:disable Style/Next
        pages << [track_exercise_dig_deeper_path(track, exercise), exercise.updated_at, :monthly, 0.75]

        exercise.approaches.each do |approach|
          pages << [track_exercise_approach_path(track, exercise, approach), approach.updated_at, :monthly, 0.75]
        end

        exercise.articles.each do |article|
          pages << [track_exercise_article_path(track, exercise, article), article.updated_at, :monthly, 0.75]
        end
      end
    end

    render xml: pages_to_xml(pages)
  end

  # The forum's thread lists, each by the URL that names it as canonical (see
  # Inertia::Forum::Page).
  def forum
    pages = Forum::RetrieveSitemapLists.().map do |category, track, exercise, locale, last_posted_at|
      [forum_category_url(category, track:, exercise:, language: locale), last_posted_at, :daily, category ? 0.7 : 0.8]
    end

    render xml: pages_to_xml(pages)
  end

  # Every page of each thread, by the URL that names it as canonical (see
  # Inertia::Forum::Thread).
  def forum_threads
    pages = []
    Forum::Thread::RetrieveForSitemap.(params[:page]).each do |thread, num_pages|
      url = forum_thread_url(thread.slug, thread)
      pages << [url, thread.last_posted_at, :weekly, 0.7]
      (2..num_pages).each { |page| pages << ["#{url}?page=#{page}", thread.last_posted_at, :weekly, 0.6] }
    end

    render xml: pages_to_xml(pages)
  end

  private
  # Sitemaps are cached for everyone, so admins' access to the forum before it
  # opens doesn't apply here.
  def ensure_forum_enabled!
    render_404 unless Site::Settings.forum_enabled?
  end

  def forum_locale_disallows
    (I18n.available_locales - [I18n.default_locale]).map { |locale| "Disallow: /#{locale}/forum" }.join("\n")
  end

  # Sitemaps are crawler-only and exist to be re-read roughly daily, so
  # a day of staleness costs nothing and keeps the expensive per-track
  # queries off the origin almost entirely. There is no purge path: these
  # simply expire.
  def cache_sitemap! = cache_public_action!(edge_ttl: 1.day)

  # An hour keeps crawler traffic off the origin while letting a change
  # to the rules reach crawlers the same day.
  def cache_robots_txt! = cache_public_action!(edge_ttl: 1.hour)

  # Each page is listed once, by its English URL. Listing every locale's URL with
  # every locale as an hreflang alternate grows with the square of the number of
  # served locales, and at 19 locales the large track sitemaps (e.g. Python) built
  # documents big enough to exhaust a webserver's memory. The pages themselves
  # declare their alternates (see MetaTagsHelper), which is where crawlers find them.
  #
  # The XML is written straight into a string. Nokogiri's builder holds the whole
  # document as a tree of nodes, which costs many times the size of the output.
  def pages_to_xml(pages)
    xml = +%(<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="#{SITEMAP_XMLNS}">\n)
    pages.each do |loc, lastmod, changefreq, priority|
      xml << "  <url>\n"
      xml << "    <loc>#{xml_text(loc)}</loc>\n"
      xml << "    <lastmod>#{lastmod.xmlschema}</lastmod>\n"
      xml << "    <changefreq>#{changefreq}</changefreq>\n"
      xml << "    <priority>#{priority}</priority>\n"
      xml << "  </url>\n"
    end
    xml << "</urlset>\n"
  end

  def xml_text(value) = value.to_s.encode(xml: :text)
end
