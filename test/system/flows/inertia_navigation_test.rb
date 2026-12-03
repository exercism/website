require "application_system_test_case"
require_relative "../../support/capybara_helpers"

# Turbo can't swap in a page rendered with Inertia, so a link from a Turbo page
# to one is a full page load, with no Turbo fetch first (see
# app/javascript/utils/inertia-paths.ts). Each test sets a marker on the page it
# starts from. A Turbo swap keeps the marker, and a full page load loses it.
# Without that check, Turbo would fetch the page and then reload it, so the
# marker is lost either way. The tests also record Turbo's fetches in
# sessionStorage, which survives a page load, and check that none was for the
# page.
module Flows
  class InertiaNavigationTest < ApplicationSystemTestCase
    include CapybaraHelpers

    test "a link from a Turbo page to /about is a full page load" do
      use_capybara_host do
        visit_turbo_page
        mark_page

        within("#site-footer") { click_on "About Exercism" }

        assert_about_page
        assert_page_was_reloaded
        assert_no_turbo_fetch_for about_path
      end
    end

    test "the About link in the header menu is a full page load" do
      use_capybara_host do
        visit_turbo_page
        mark_page

        open_header_more_menu
        find("#site-header a[href='#{about_path}']").click

        assert_about_page
        assert_page_was_reloaded
        assert_no_turbo_fetch_for about_path
      end
    end

    test "Back and Forward work between a Turbo page and /about" do
      use_capybara_host do
        visit_turbo_page
        within("#site-footer") { click_on "About Exercism" }
        assert_about_page

        page.go_back
        assert_current_path perks_path
        assert_css "#page-partners"
        assert_no_css "#page-about"

        page.go_forward
        assert_about_page
      end
    end

    test "a link to an ordinary Turbo page is a Turbo swap" do
      use_capybara_host do
        visit_turbo_page
        mark_page

        within("#site-footer") { click_on "Our team" }

        assert_current_path team_about_path
        assert_page_was_not_reloaded
        assert_includes JSON.parse(page.evaluate_script("sessionStorage.getItem('turboFetches')")), team_about_path
      end
    end

    test "a locale-prefixed path is a full page load, in that locale" do
      use_capybara_host do
        visit_turbo_page
        mark_page

        page.execute_script(<<~JS)
          const link = document.createElement('a')
          link.href = '/de/about?ref=test'
          link.textContent = 'About, in German'
          document.querySelector('turbo-frame#tf-main').prepend(link)
        JS
        click_on "About, in German"

        assert_current_path "/de/about?ref=test"
        assert_css "#page-about"
        assert_page_was_reloaded
        assert_no_turbo_fetch_for "/de/about"
        assert_equal "de", page.evaluate_script("document.documentElement.lang")
      end
    end

    private
    # A page with no tracks or other data to create. The tracks page isn't used
    # because it pushes its own history entry when it loads, which would end
    # Forward.
    def visit_turbo_page
      visit perks_path
      assert_css "#page-partners"
    end

    def open_header_more_menu
      find("#site-header", text: "More").find("a, button, li", text: "More", match: :first).hover
    end

    def mark_page
      page.execute_script(<<~JS)
        window.__turboMarker = true
        sessionStorage.setItem('turboFetches', '[]')
        document.addEventListener('turbo:before-fetch-request', (event) => {
          const fetches = JSON.parse(sessionStorage.getItem('turboFetches'))
          fetches.push(event.detail.url.pathname)
          sessionStorage.setItem('turboFetches', JSON.stringify(fetches))
        })
      JS
    end

    def assert_no_turbo_fetch_for(path)
      fetches = JSON.parse(page.evaluate_script("sessionStorage.getItem('turboFetches')"))

      refute_includes fetches, path
    end

    def assert_about_page
      assert_current_path about_path
      assert_css "#page-about h1", text: "Exercism"
    end

    def assert_page_was_reloaded
      refute page.evaluate_script("window.__turboMarker === true")
    end

    def assert_page_was_not_reloaded
      assert page.evaluate_script("window.__turboMarker === true")
    end
  end
end
