require "test_helper"

class SitemapsControllerTest < ActionDispatch::IntegrationTest
  test "robots.txt disallows the auth pages, community solutions and the forum in every locale, and the advert redirects" do
    get "/robots.txt"

    assert_response :ok
    assert_equal "text/plain", response.media_type
    assert_includes response.body, "User-agent: *\n"
    assert_includes response.body, "Disallow: /users/\n"
    assert_includes response.body, "Disallow: /*/users/\n"
    assert_includes response.body, "Disallow: /*/tracks/*/exercises/*/solutions\n"
    assert_includes response.body, "Disallow: /adverts/\n"
    assert_includes response.body, "Disallow: /de/forum\n"
    refute_includes response.body, "Disallow: /en/forum"
    assert_includes response.body, "Allow: /\n"
    assert_match %r{^Sitemap: https?://.+/sitemap\.xml$}, response.body
  end

  test "track sitemap lists each page once, by its English url" do
    track = create :track, slug: "ruby"

    with_available_locales(:hu) do
      get "/sitemap-tracks-#{track.slug}.xml"
    end

    assert_response :ok
    doc = Nokogiri::XML(response.body)
    doc.remove_namespaces!
    locs = doc.xpath("//url/loc").map(&:text)

    assert_equal locs.uniq, locs
    assert_includes locs, "http://test.exercism.org/tracks/ruby"
    refute(locs.any? { |loc| loc.include?("/hu/") })
    assert_empty doc.xpath("//link")
  end

  test "track sitemap leaves out wip concepts" do
    track = create :track, slug: "ruby"
    active_concept = create(:concept, track:)
    wip_concept = create(:concept, track:, status: :wip)

    get "/sitemap-tracks-#{track.slug}.xml"

    assert_includes response.body, track_concept_url(track, active_concept)
    refute_includes response.body, track_concept_url(track, wip_concept)
  end

  test "sitemap index lists the general, profiles and track sitemaps" do
    track = create :track, slug: "ruby"

    get "/sitemap.xml"

    assert_response :ok
    doc = Nokogiri::XML(response.body, &:strict)
    doc.remove_namespaces!

    assert_equal [
      "http://test.exercism.org/sitemap-general.xml",
      "http://test.exercism.org/sitemap-profiles.xml",
      "http://test.exercism.org/sitemap-tracks-#{track.slug}.xml",
      "http://test.exercism.org/sitemap-forum.xml"
    ], doc.xpath("//sitemapindex/sitemap/loc").map(&:text)
  end

  test "sitemap index lists a sitemap for each batch of forum threads" do
    Forum::Thread::RetrieveForSitemap.stubs(:num_sitemaps).returns(2)

    get "/sitemap.xml"

    doc = Nokogiri::XML(response.body, &:strict)
    doc.remove_namespaces!
    locs = doc.xpath("//sitemapindex/sitemap/loc").map(&:text)
    assert_equal [
      "http://test.exercism.org/sitemap-forum.xml",
      "http://test.exercism.org/sitemap-forum-threads-1.xml",
      "http://test.exercism.org/sitemap-forum-threads-2.xml"
    ], locs.last(3)
  end

  test "forum sitemap lists the thread lists a signed-out visitor can see, with their last post" do
    track = create :track, slug: "ruby"
    exercise = create(:practice_exercise, track:, slug: "bob")
    create :forum_thread, category: Forum::Category.find(:support_content), track:, exercise:,
      last_posted_at: Time.utc(2026, 3, 1)
    create :forum_thread, category: Forum::Category.find(:support_translation), locale: "pt-BR",
      last_posted_at: Time.utc(2026, 1, 1)
    create :forum_thread, category: Forum::Category.find(:programming), last_posted_at: Time.utc(2026, 4, 1)
    create :forum_thread, category: Forum::Category.find(:off_topic), track:, last_posted_at: Time.utc(2026, 2, 1)
    create :forum_thread, category: Forum::Category.find(:building_moderators), last_posted_at: Time.utc(2026, 5, 1)

    get "/sitemap-forum.xml"

    assert_response :ok
    doc = Nokogiri::XML(response.body, &:strict)
    doc.remove_namespaces!
    lastmods = doc.xpath("//urlset/url").to_h { |url| [url.at_xpath("loc").text, url.at_xpath("lastmod").text] }
    base = "http://test.exercism.org/forum"
    assert_equal({
      base => Time.utc(2026, 4, 1).xmlschema,
      "#{base}/support" => Time.utc(2026, 3, 1).xmlschema,
      "#{base}/support/exercises-and-content" => Time.utc(2026, 3, 1).xmlschema,
      "#{base}/support/exercises-and-content/ruby" => Time.utc(2026, 3, 1).xmlschema,
      "#{base}/support/exercises-and-content/ruby/bob" => Time.utc(2026, 3, 1).xmlschema,
      "#{base}/support/translation" => Time.utc(2026, 1, 1).xmlschema,
      "#{base}/support/translation/pt-BR" => Time.utc(2026, 1, 1).xmlschema,
      "#{base}/programming" => Time.utc(2026, 4, 1).xmlschema,
      "#{base}/programming/general" => Time.utc(2026, 4, 1).xmlschema,
      "#{base}/off-topic" => Time.utc(2026, 2, 1).xmlschema
    }, lastmods)
  end

  test "forum thread sitemap lists every page of each thread a signed-out visitor can find" do
    long = create :forum_thread, last_posted_at: Time.utc(2026, 3, 1)
    (Forum::Post::PER_PAGE + 1).times { create(:forum_post, thread: long) }
    short = create :forum_thread
    create(:forum_post, thread: short)
    create(:forum_post, thread: short, moderation_status: :unclassified)
    create :forum_thread, category: Forum::Category.find(:building_moderators)
    hidden = create :forum_thread
    create :forum_post, thread: hidden, moderation_status: :unclassified

    get "/sitemap-forum-threads-1.xml"

    assert_response :ok
    doc = Nokogiri::XML(response.body, &:strict)
    doc.remove_namespaces!
    base = "http://test.exercism.org/forum/t"
    assert_equal [
      "#{base}/#{long.slug}/#{long.id}",
      "#{base}/#{long.slug}/#{long.id}?page=2",
      "#{base}/#{short.slug}/#{short.id}"
    ], doc.xpath("//urlset/url/loc").map(&:text)
    assert_equal Time.utc(2026, 3, 1).xmlschema, doc.at_xpath("//urlset/url/lastmod").text
  end

  test "track sitemap is well-formed and describes each page" do
    track = create :track, slug: "ruby"

    get "/sitemap-tracks-#{track.slug}.xml"

    assert_response :ok
    doc = Nokogiri::XML(response.body, &:strict)
    assert_equal "http://www.sitemaps.org/schemas/sitemap/0.9", doc.root.namespace.href
    doc.remove_namespaces!

    url = doc.xpath("//urlset/url").find { |node| node.at_xpath("loc").text == "http://test.exercism.org/tracks/ruby" }
    assert_equal track.updated_at.xmlschema, url.at_xpath("lastmod").text
    assert_equal "monthly", url.at_xpath("changefreq").text
    assert_equal "0.9", url.at_xpath("priority").text
  end
end
