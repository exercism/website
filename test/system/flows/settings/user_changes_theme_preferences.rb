require "application_system_test_case"
require_relative "../../../support/capybara_helpers"

module Flows
  module Settings
    class UserChangesThemePrefrencesTest < ApplicationSystemTestCase
      include CapybaraHelpers

      test "insider user updates theme preferences" do
        user = create :user, :insider

        use_capybara_host do
          sign_in!(user)
          visit user_preferences_settings_path

          find("#dark-theme").click
          assert page.has_css?('body.theme-dark')

          find("#system-theme").click
          assert page.has_css?('body.theme-system')

          find("#sepia-theme").click
          assert page.has_css?('body.theme-sepia')

          find("#matrix-theme").click
          assert page.has_css?('body.theme-matrix')

          find("#pink-theme").click
          assert page.has_css?('body.theme-pink')

          find("#paper-theme").click
          assert page.has_css?('body.theme-paper')

          find("#amber-theme").click
          assert page.has_css?('body.theme-amber')

          find("#synthwave-theme").click
          assert page.has_css?('body.theme-synthwave')

          find("#light-theme").click
          assert page.has_css?('body.theme-light')

          find("button.toggle-button").click
          assert page.has_css?('body.theme-dark')
        end
      end

      test "lifetime insider user updates theme preferences" do
        user = create :user, :lifetime_insider

        use_capybara_host do
          sign_in!(user)
          visit user_preferences_settings_path

          find("#dark-theme").click
          assert page.has_css?('body.theme-dark')

          find("#system-theme").click
          assert page.has_css?('body.theme-system')

          find("#sepia-theme").click
          assert page.has_css?('body.theme-sepia')

          find("#light-theme").click
          assert page.has_css?('body.theme-light')

          find("button.toggle-button").click
          assert page.has_css?('body.theme-dark')
        end
      end

      test "lifetime insider user updates theme preferences and it persists" do
        user = create :user, :lifetime_insider

        use_capybara_host do
          sign_in!(user)
          visit user_preferences_settings_path

          find("#dark-theme").click
          assert page.has_css?('body.theme-dark')
          # 1 second debounce
          sleep 1
          visit dashboard_path

          assert page.has_css?('body.theme-dark')
        end
      end

      test "non-insider user updates theme preferences" do
        user = create :user

        use_capybara_host do
          sign_in!(user)
          visit user_preferences_settings_path

          find("button.toggle-button").click
          assert page.has_css?('body.theme-dark')

          find("#sepia-theme").click
          assert page.has_css?('body.theme-sepia')

          find("#light-theme").click
          assert page.has_css?('body.theme-light')

          find("#dark-theme").click
          assert page.has_css?('body.theme-dark')

          find("#system-theme").click
          assert page.has_css?('body.theme-system')
        end
      end
    end
  end
end
