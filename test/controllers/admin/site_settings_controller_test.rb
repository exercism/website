require "test_helper"

class Admin::SiteSettingsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in!(create(:user, :admin))
  end

  test "edit shows the form" do
    get edit_admin_site_settings_url

    assert_response :success
    assert_includes response.body, "Show the maintenance banner"
  end

  test "update changes the settings" do
    patch admin_site_settings_url,
      params: { site_settings: { maintenance_banner_enabled: "1", maintenance_banner_minutes: "15" } }

    assert_redirected_to edit_admin_site_settings_url
    settings = Site::Settings.instance
    assert settings.maintenance_banner_enabled?
    assert_equal 15, settings.maintenance_banner_minutes
    assert Site::Settings.maintenance_banner_enabled?
  end

  test "update turns the banner off" do
    Site::Settings.instance.update!(maintenance_banner_enabled: true)

    patch admin_site_settings_url, params: { site_settings: { maintenance_banner_enabled: "0" } }

    assert_redirected_to edit_admin_site_settings_url
    refute Site::Settings.instance.maintenance_banner_enabled?
  end

  test "update opens and closes the forum and messages" do
    close_forum!
    close_messages!

    patch admin_site_settings_url, params: { site_settings: { forum_enabled: "1", messages_enabled: "1" } }

    assert_redirected_to edit_admin_site_settings_url
    assert Site::Settings.forum_enabled?
    assert Site::Settings.messages_enabled?

    patch admin_site_settings_url, params: { site_settings: { forum_enabled: "0", messages_enabled: "0" } }

    refute Site::Settings.forum_enabled?
    refute Site::Settings.messages_enabled?
  end

  test "update rejects invalid minutes" do
    patch admin_site_settings_url, params: { site_settings: { maintenance_banner_minutes: "0" } }

    assert_response :unprocessable_entity
    assert_equal 5, Site::Settings.instance.maintenance_banner_minutes
  end
end
