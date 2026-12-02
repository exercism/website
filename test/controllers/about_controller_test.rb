require "test_helper"

class AboutControllerTest < ActionDispatch::IntegrationTest
  test "show renders the About/Show Inertia page" do
    get about_path

    assert_response :ok
    assert_inertia_component "About/Show"
    assert_inertia_props(
      copy: I18n.t("about.show").deep_transform_keys { |key| key.to_s.camelize(:lower) }.deep_symbolize_keys,
      links: { donate: donate_path, contributingTasks: contributing_tasks_path },
      aboutNav: {
        copy: {
          aboutExercism: "About Exercism",
          ourImpact: "Our Impact",
          team: "Team",
          supporters: "Supporters",
          partners: "Partners"
        },
        links: {
          about: about_path,
          impact: impact_about_path,
          team: team_about_path,
          individualSupporters: individual_supporters_about_path,
          partners: about_partners_path
        }
      },
      meta: {
        title: "About Exercism",
        description: "Learn about Exercism: our vision, mission, and strategy.",
        url: about_url,
        imageUrl: "#{Exercism.config.website_icons_host}/meta/og.png",
        canonicalUrl: about_url,
        alternates: Locale::Alternates.(about_url).map { |hreflang, href| { hreflang:, href: } }
      }
    )
  end

  test "show leaves the page's own head tags to PageHead" do
    get about_path

    assert_select "title", count: 0
    assert_select "meta[name=description]", count: 0
    assert_select "link[rel=canonical]", count: 0
    assert_select "meta[property='og:title']", count: 0
    assert_select "meta[name='twitter:title']", count: 0
    assert_select "meta[property='og:site_name'][content=Exercism]"
  end

  test "show renders the stylesheet and Inertia root in the site layout" do
    get about_path

    assert_select "link[rel=stylesheet][href*=about]"
    assert_select "meta[name=turbo-visit-control][content=reload]"
    assert_select "body[data-turbo=false]"
    assert_select "script[data-page=app][type='application/json']"
    assert_select "div#app"
    assert_select "turbo-frame#tf-main", count: 0
  end

  test "show renders the full layout for a Turbo frame request" do
    get about_path, headers: { "Turbo-Frame" => "tf-main" }

    assert_select "html"
    assert_select "meta[name=turbo-visit-control][content=reload]"
  end

  test "show answers an Inertia visit with JSON" do
    get about_path, headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }

    assert_response :ok
    assert_equal "true", response.headers["X-Inertia"]
    assert_equal "About/Show", response.parsed_body["component"]
  end

  test "a HAML page's head lists the Inertia pages, so Turbo can load them with a full page load" do
    get team_about_path

    assert_select "meta[name=inertia-paths]" do |elements|
      paths = JSON.parse(elements.first["content"])["paths"]
      assert(paths.any? { |path| Regexp.new(path["pattern"]).match?("/about") })
    end
  end
end
