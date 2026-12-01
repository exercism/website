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
      }
    )
  end

  test "show renders the meta tags, stylesheet and Inertia root in the site layout" do
    get about_path

    assert_select "title", "About Exercism"
    assert_select "meta[name=description][content=?]", "Learn about Exercism: our vision, mission, and strategy."
    assert_select "link[rel=canonical][href=?]", about_url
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
end
