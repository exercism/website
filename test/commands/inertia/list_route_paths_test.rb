require "test_helper"

class Inertia::ListRoutePathsTest < ActiveSupport::TestCase
  test "lists the about page, and no HAML page" do
    patterns = Inertia::ListRoutePaths.()[:paths].map { |path| Regexp.new(path[:pattern]) }

    assert(patterns.any? { |pattern| pattern.match?("/about") })
    assert(patterns.none? { |pattern| pattern.match?("/about/team") })
    assert(patterns.none? { |pattern| pattern.match?("/tracks") })
    assert(patterns.none? { |pattern| pattern.match?("/") })
  end

  test "allows a trailing slash and a format, and marks the page as localized" do
    paths = Inertia::ListRoutePaths.()[:paths]
    about = paths.find { |path| Regexp.new(path[:pattern]).match?("/about") }

    assert about[:localized]
    assert_match Regexp.new(about[:pattern]), "/about/"
    assert_match Regexp.new(about[:pattern]), "/about.html"
  end

  test "lists the locales that can prefix a path" do
    locales = Inertia::ListRoutePaths.()[:locales]

    assert_includes locales, "de"
    assert_includes locales, "es-419"
    refute_includes locales, "en"
  end

  test "matches the segments of a route with parameters" do
    routes = ActionDispatch::Routing::RouteSet.new
    routes.draw do
      scope "(:locale)", constraints: { locale: /de/ } do
        defaults inertia: true do
          get "forum/threads/:id", to: "forum#show", constraints: { id: /\d+/ }
          get "forum/files/*path", to: "forum#file"
        end
        get "forum/plain", to: "forum#plain"
      end
    end
    Rails.application.stubs(:routes).returns(routes)

    paths = Inertia::ListRoutePaths.()[:paths]
    patterns = paths.map { |path| Regexp.new(path[:pattern]) }

    assert(patterns.any? { |pattern| pattern.match?("/forum/threads/42") })
    assert(patterns.none? { |pattern| pattern.match?("/forum/threads/abc") })
    assert(patterns.none? { |pattern| pattern.match?("/forum/threads/42/edit") })
    assert(patterns.any? { |pattern| pattern.match?("/forum/files/a/b.txt") })
    assert(patterns.none? { |pattern| pattern.match?("/forum/plain") })
  end
end
