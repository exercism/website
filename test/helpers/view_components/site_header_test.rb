require "test_helper"

class ViewComponents::HeaderTest < ActionView::TestCase
  # The app's controllers give every view this helper, and the test controller doesn't.
  setup do
    def view.namespace_name = nil
  end

  test "show support message when not logged in" do
    skip
    site_header_component = ViewComponents::SiteHeader.new
    site_header_component.stubs(namespace_name: "mentoring")

    html = render(site_header_component)

    assert_includes html, "Please support us if you can!"
  end

  test "show support message when logged in but not a donor" do
    skip
    site_header_component = ViewComponents::SiteHeader.new
    site_header_component.stubs(namespace_name: "mentoring")
    user = create :user
    sign_in! user

    html = render(site_header_component)

    assert_includes html, "Please support us if you can!"
  end

  test "don't show support message when logged in and a donor" do
    skip
    site_header_component = ViewComponents::SiteHeader.new
    site_header_component.stubs(namespace_name: "mentoring")
    user = create :user, :donor
    sign_in! user

    html = render(site_header_component)

    refute_includes html, "Please support us if you can!"
  end

  test "signed-in users see the maintenance banner when it is on" do
    Site::Settings.instance.update!(maintenance_banner_enabled: true, maintenance_banner_minutes: 12)
    sign_in!(create(:user))

    html = render(ViewComponents::SiteHeader.new)

    assert_includes html, "scheduled maintenance for ~12 minutes."
  end

  test "the maintenance banner uses the singular for one minute" do
    Site::Settings.instance.update!(maintenance_banner_enabled: true, maintenance_banner_minutes: 1)
    sign_in!(create(:user))

    html = render(ViewComponents::SiteHeader.new)

    assert_includes html, "scheduled maintenance for ~1 minute."
  end

  test "signed-in users do not see the maintenance banner when it is off" do
    sign_in!(create(:user))

    html = render(ViewComponents::SiteHeader.new)

    refute_includes html, "scheduled maintenance"
    assert_includes html, "Please donate if you can!"
  end

  test "signed-out visitors do not see the maintenance banner" do
    Site::Settings.instance.update!(maintenance_banner_enabled: true)

    def view.path_for_locale(locale) = Locale::SwapInPath.("/", locale)
    html = render(ViewComponents::SiteHeader.new)

    refute_includes html, "scheduled maintenance"
    assert_includes html, "Jiki!"
  end

  test "submenu links are locale-prefixed" do
    catalog = { components: { nav_submenus: { learn: { tracks: { title: "Nyelvi kurzusok" } } } } }

    # The switcher reaches the controller for this, and there is no controller here.
    def view.path_for_locale(locale) = Locale::SwapInPath.("/", locale)

    with_published_translations(hu: { backend: catalog }) do
      assert_includes render(ViewComponents::SiteHeader.new), %(href="/tracks")

      # An anonymous visitor on a /hu page
      I18n.with_locale(:hu) do
        html = Current.set(url_locale: :hu) { render(ViewComponents::SiteHeader.new) }
        assert_includes html, "Nyelvi kurzusok"
        assert_includes html, %(href="/hu/tracks")
        refute_includes html, %(href="/tracks")
        assert_includes html, %(href="/r/discord")
      end

      assert_includes render(ViewComponents::SiteHeader.new), %(href="/tracks")
    end
  end

  test "learn is the selected section on track pages" do
    sign_in!(create(:user))
    site_header_component = ViewComponents::SiteHeader.new
    site_header_component.stubs(namespace_name: "tracks")

    html = render(site_header_component)

    assert_includes html, %(<li class="nav-element selected">)
  end

  test "no section is selected away from the track pages" do
    sign_in!(create(:user))
    site_header_component = ViewComponents::SiteHeader.new
    site_header_component.stubs(namespace_name: nil, controller_name: "dashboard")

    html = render(site_header_component)

    refute_includes html, "nav-element selected"
  end
end
