# The base class for every page rendered with Inertia. A page object knows
# everything about its page: the React component in app/javascript/pages, its
# props, the stylesheets to load, its head tags, whether the server renders it
# and whether it has the site header and footer. A controller renders one with
# render inertia_page: Inertia::About.new (see InertiaConcern).
class Inertia::Page
  extend Mandate::Memoize

  # The React page in app/javascript/pages, such as "About/Show"
  def component = raise(NotImplementedError)

  def props = {}

  # The stylesheets a HAML view would load with require_stylesheet
  def stylesheets = []

  # Every public page (one a signed-out visitor can reach) renders on the
  # server. A signed-in page may too, to show a skeleton of itself while its
  # JavaScript loads.
  def ssr? = false

  # A page that fills the window, such as the editor, leaves out the site
  # header and footer.
  def site_chrome? = true

  # The page's own title, description, canonical_url and image_url for its
  # head tags. Each one left out gets the value the HAML layout would use.
  def page_meta = {}

  # The renderer hands the page the view context, as Rails does for a
  # ViewComponent, and gets back the arguments for inertia_rails' renderer.
  def render_in(view_context)
    @view_context = view_context

    {
      inertia: component,
      props: props.merge(meta: meta(**page_meta)),
      layout: "inertia",
      view_data: { stylesheets:, site_chrome: site_chrome? }
    }
  end

  private
  # The view context, for route helpers and the meta tag helpers
  def helpers = @view_context

  def t(...) = I18n.t(...)

  # The values for the head tags rendered by PageHead
  # (app/javascript/inertia/PageHead.tsx), worked out by the same helpers as
  # layouts/_page_meta_tags.html.haml. Each argument matches a content_for a
  # HAML view would set.
  def meta(title: nil, description: nil, canonical_url: nil, image_url: nil)
    canonical_url = helpers.canonical_url_for(canonical_url)

    {
      title: title || helpers.meta_title,
      description: description || helpers.meta_description,
      url: helpers.meta_url,
      image_url: image_url || helpers.meta_image_url,
      canonical_url:,
      alternates: helpers.hreflang_alternates_for(canonical_url).map { |hreflang, href| { hreflang:, href: } }
    }
  end

  # Wraps a prop whose keys are data, such as a hash keyed by file path, so the
  # prop transformer leaves them as they are. The transformer only walks hashes
  # and arrays, and the JSON comes from as_json. For example, "test_helper.py"
  # stays "test_helper.py" and doesn't become "testHelper.py".
  RawKeys = Data.define(:value) do
    def as_json(*) = value.as_json
  end

  def raw_keys(value) = RawKeys.new(value)

  # Every string under a locale scope, as a hash for props. The English strings
  # give the list of keys, and each one goes through t() on its own in the
  # current locale. A key missing from a translation behaves as it does in a
  # HAML view: it isn't replaced with English, and the backend reports it to
  # Sentry.
  def translations(scope)
    translate_tree = lambda do |tree, path|
      tree.to_h do |key, value|
        key_path = "#{path}.#{key}"
        [key, value.is_a?(Hash) ? translate_tree.(value, key_path) : I18n.t(key_path)]
      end
    end

    translate_tree.(I18n.t(scope, locale: I18n.default_locale), scope)
  end
end
