require "application_system_test_case"
require_relative "../../support/capybara_helpers"

module Flows
  class TurboNavigationTest < ApplicationSystemTestCase
    include CapybaraHelpers

    test "a Turbo swap changes the page title, and Back restores it" do
      use_capybara_host do
        visit perks_path
        assert_css "#page-partners"
        assert_title "Exercism"

        within("#site-footer") { click_on "Our team" }

        assert_current_path team_about_path
        assert_title "Exercism's Team"

        page.go_back

        assert_current_path perks_path
        assert_title "Exercism"
      end
    end
  end
end
