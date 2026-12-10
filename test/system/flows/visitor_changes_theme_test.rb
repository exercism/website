require "application_system_test_case"
require_relative "../../support/capybara_helpers"

module Flows
  class VisitorChangesThemeTest < ApplicationSystemTestCase
    include CapybaraHelpers

    test "signed-out visitor switches theme and it is kept" do
      use_capybara_host do
        visit tracks_path
        assert_css "body.theme-light"

        find("#site-header button.toggle-button").click
        assert_css "body.theme-dark"

        visit tracks_path
        assert_css "body.theme-dark"

        find("#site-header .exercism-link").click
        assert_current_path root_path
        assert_css "body.theme-dark"

        visit tracks_path
        find("#site-header button.toggle-button").click
        assert_css "body.theme-light"

        visit tracks_path
        assert_css "body.theme-light"
      end
    end
  end
end
