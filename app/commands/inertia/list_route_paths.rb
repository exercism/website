# Lists the paths of the pages rendered with Inertia, for the browser. A route
# marks its page with `defaults inertia: true` in config/routes. The browser
# loads these pages with a full page load, because Turbo can't swap them in.
#
# Each path is a regular expression source that matches a URL's pathname,
# without a locale prefix. A path in `localized` can also arrive with a locale
# prefix (/de/about), and the list of locales says which prefixes count.
#
#   { locales: ["de", "fr"],
#     paths: [{ pattern: "^/about(?:\\.[^/.?]+)?/?$", localized: true }] }
class Inertia::ListRoutePaths
  include Mandate

  LOCALE_PREFIX = "(/:locale)".freeze

  def call
    {
      locales: (I18n.available_locales - [I18n.default_locale]).map(&:to_s),
      paths: inertia_routes.map { |route| path_for(route) }.uniq
    }
  end

  private
  def inertia_routes
    Rails.application.routes.routes.select do |route|
      route.defaults[:inertia] && route.verb == "GET"
    end
  end

  def path_for(route)
    spec = route.path.spec.to_s
    localized = spec.start_with?(LOCALE_PREFIX)
    spec = spec.delete_prefix(LOCALE_PREFIX)

    { pattern: "^#{pattern_for(spec, route)}/?$", localized: }
  end

  # Turns a route's path ("/forum/threads/:id(.:format)") into a regular
  # expression source that JavaScript can run: each :segment matches one path
  # segment, unless the route constrains it, and each (optional) group is optional.
  def pattern_for(spec, route)
    spec.gsub(/\(|\)|[:*]\w+|[^()*:]+/) do |token|
      case token
      when "(" then "(?:"
      when ")" then ")?"
      when /\A:(\w+)\z/ then "(?:#{route.requirements[::Regexp.last_match(1).to_sym]&.source || '[^/.?]+'})"
      when /\A\*\w+\z/ then ".+"
      else Regexp.escape(token)
      end
    end
  end
end
