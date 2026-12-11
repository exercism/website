require "test_helper"

class Site::SettingsTest < ActiveSupport::TestCase
  test "instance creates the row with defaults" do
    assert_difference -> { Site::Settings.count }, 1 do
      settings = Site::Settings.instance

      refute settings.maintenance_banner_enabled?
      assert_equal 5, settings.maintenance_banner_minutes
    end
  end

  test "instance reuses the existing row" do
    settings = Site::Settings.instance

    assert_no_difference -> { Site::Settings.count } do
      assert_equal settings, Site::Settings.instance
    end
  end

  test "minutes must be a positive whole number" do
    settings = Site::Settings.instance

    [0, -1, 2.5, nil].each do |minutes|
      settings.maintenance_banner_minutes = minutes
      refute settings.valid?, "#{minutes.inspect} should be invalid"
    end

    settings.maintenance_banner_minutes = 10
    assert settings.valid?
  end

  test "the cached values change when the settings change" do
    refute Site::Settings.maintenance_banner_enabled?
    assert_equal 5, Site::Settings.maintenance_banner_minutes

    Site::Settings.instance.update!(maintenance_banner_enabled: true, maintenance_banner_minutes: 20)

    assert Site::Settings.maintenance_banner_enabled?
    assert_equal 20, Site::Settings.maintenance_banner_minutes
  end

  test "the values are read from the cache" do
    Site::Settings.maintenance_banner_enabled?

    # update_column skips the callbacks, so the cache is not cleared
    Site::Settings.instance.update_column(:maintenance_banner_enabled, true)

    refute Site::Settings.maintenance_banner_enabled?
  end

  test "the forum and messages are closed until an admin opens them" do
    assert_equal "false", Site::Settings.columns_hash["forum_enabled"].default
    assert_equal "false", Site::Settings.columns_hash["messages_enabled"].default
  end

  test "the forum and messages flags change as soon as the settings do" do
    close_forum!
    close_messages!
    refute Site::Settings.forum_enabled?
    refute Site::Settings.messages_enabled?

    Site::Settings.instance.update!(forum_enabled: true, messages_enabled: true)

    assert Site::Settings.forum_enabled?
    assert Site::Settings.messages_enabled?
  end
end
