module InertiaConcern
  extend ActiveSupport::Concern

  private
  # inertia_rails sets an XSRF-TOKEN cookie on every HTML response when this
  # returns false. A Set-Cookie header stops Cloudflare caching public pages,
  # and only Inertia pages need the cookie, so other pages skip it.
  def forgery_protection_header_only?
    super || !@_inertia_rendering
  end

  # Renders a React page from app/javascript/pages inside the full site layout.
  # The head options are the ones a HAML view would set with content_for and
  # require_stylesheet: meta_title, meta_description, canonical_url and stylesheets.
  def render_inertia(component, props: {}, **head)
    render inertia: component, props:, layout: "inertia", view_data: { head: }
  end

  # Every string under a locale scope, as a hash for props. Each string goes
  # through t() on its own, so a key missing from a translation falls back to
  # English just as it would in a HAML view.
  def inertia_translations(scope)
    translate_tree = lambda do |tree, path|
      tree.to_h do |key, value|
        key_path = "#{path}.#{key}"
        [key, value.is_a?(Hash) ? translate_tree.(value, key_path) : I18n.t(key_path)]
      end
    end

    translate_tree.(I18n.t(scope, locale: I18n.default_locale), scope)
  end
end
