# The base class for every page rendered with Inertia. A page object knows
# everything about its page. It declares its settings with the class macros
# below, and defines props (and anything else that changes per request) as
# instance methods. A controller renders one with
# render inertia_page: Inertia::About.new (see InertiaConcern).
#
#   class Inertia::About < Inertia::Page
#     component "About/Show"
#     stylesheets :about
#     access :public
#     canonical_url :about_url
#
#     def props = { ... }
#   end
#
# Every page renders on the server, as itself or as a skeleton of itself (see
# useHydrated).
class Inertia::Page
  extend Mandate::Memoize

  ACCESS_LEVELS = %i[public private].freeze

  class MissingDeclarationError < StandardError; end

  class_attribute :declared_component, :declared_stylesheets, :declared_access,
    :declared_meta_scope, :declared_canonical_url, instance_accessor: false
  class_attribute :declared_site_chrome, instance_accessor: false, default: true
  class_attribute :declared_english_canonical, instance_accessor: false, default: false

  class << self
    # The React page in app/javascript/pages, such as "About/Show". Every page
    # names one.
    def component(name) = self.declared_component = name

    # The stylesheets a HAML view would load with require_stylesheet. The page
    # CSS is still global and shared with Turbo pages, so this exists until the
    # pages move to CSS modules.
    def stylesheets(*names) = self.declared_stylesheets = names.map(&:to_s)

    # For a page that fills the window, such as the editor. The layout leaves
    # out the site header and footer.
    def without_site_chrome = self.declared_site_chrome = false

    # Who can see the page. Every page declares :public (a signed-out visitor
    # can reach it, and Cloudflare caches it for them) or :private.
    def access(level)
      unless ACCESS_LEVELS.include?(level)
        raise ArgumentError, "#{name} declares access #{level.inspect}, but it must be :public or :private"
      end

      self.declared_access = level
    end

    # The locale scope for the page's meta_title and meta_description. It
    # defaults to the component's, so "About/Show" reads about.show.meta_title.
    def meta_scope(scope) = self.declared_meta_scope = scope

    # The page's canonical URL, worked out per request from a route helper
    # (canonical_url :about_url) or a block run on the page object
    # (canonical_url { helpers.track_exercise_url(track, exercise) }).
    def canonical_url(route_helper = nil, &block) = self.declared_canonical_url = block || route_helper

    # For a page whose substance reads the same in every locale, such as forum
    # posts, where only the interface around them is translated. Every
    # locale's copy names the English URL as canonical and has no hreflang
    # alternates, as english_canonical! does for a HAML view.
    def english_canonical = self.declared_english_canonical = true
  end

  def component = self.class.declared_component

  def stylesheets = Array(self.class.declared_stylesheets)
  def site_chrome? = self.class.declared_site_chrome

  def access = self.class.declared_access

  def public? = access == :public

  def props = {}

  # The page's head tags. If one is nil, the page gets the value the HAML
  # layout would use. A page can define any of these to replace the convention.
  def title = meta_translation(:meta_title)
  def description = meta_translation(:meta_description)
  def image_url = nil

  # Structured data for search engines, as a schema.org hash, such as a
  # BreadcrumbList. PageHead writes it into a JSON-LD script tag.
  def structured_data = nil

  def canonical_url
    case (url = self.class.declared_canonical_url)
    when Proc then instance_exec(&url)
    when Symbol, String then helpers.public_send(url)
    end
  end

  # The values interpolated into meta_title and meta_description, such as
  # { track_title: track.title }
  def meta_params = {}

  # The renderer hands the page the view context, as Rails does for a
  # ViewComponent, and gets back the arguments for inertia_rails' renderer.
  def render_in(view_context)
    validate_declarations!
    @view_context = view_context

    {
      inertia: component,
      props: props.merge(meta:, **ssr_props),
      layout: "inertia",
      view_data: { stylesheets:, site_chrome: site_chrome? }
    }
  end

  private
  def validate_declarations!
    raise MissingDeclarationError, "#{self.class.name} must declare its component" unless component
    raise MissingDeclarationError, "#{self.class.name} must declare access :public or access :private" unless access
  end

  # The view context, for route helpers and the meta tag helpers
  def helpers = @view_context

  def t(...) = I18n.t(...)

  def meta_scope = self.class.declared_meta_scope || component.split("/").map(&:underscore).join(".")

  # If the English locale has no string for the key, the page gets the
  # layout's default. A key missing from a translation behaves as it does in a
  # HAML view.
  def meta_translation(key)
    path = "#{meta_scope}.#{key}"
    return unless I18n.exists?(path, I18n.default_locale)

    I18n.t(path, **meta_params)
  end

  # The values for the head tags rendered by PageHead
  # (app/javascript/inertia/PageHead.tsx), worked out by the same helpers as
  # layouts/_page_meta_tags.html.haml.
  def meta
    helpers.english_canonical! if self.class.declared_english_canonical
    canonical_url = helpers.canonical_url_for(self.canonical_url)
    title = self.title || helpers.meta_title

    {
      title:,
      # React sets the tab's title as text, so it must not carry the HTML
      # escapes that the helper adds (such as &#39; for an apostrophe).
      document_title: CGI.unescapeHTML(helpers.document_title(title).to_str),
      description: description || helpers.meta_description,
      url: helpers.meta_url,
      image_url: image_url || helpers.meta_image_url,
      canonical_url:,
      alternates: helpers.hreflang_alternates_for(canonical_url).map { |hreflang, href| { hreflang:, href: } }
    }.tap do |meta|
      # A string, so that the prop transformer leaves its keys alone. It goes
      # into a script tag, so json_escape stops a "</script>" in a title from
      # ending the tag.
      meta[:structured_data] = ERB::Util.json_escape(structured_data.to_json) if structured_data
    end
  end

  # The locale and its frontend catalog's version, which the SSR server renders
  # with (see app/javascript/inertia/server-render.tsx). The browser reads the
  # same values from the exercism-locale and exercism-i18n-catalog meta tags.
  # Only a full page load renders on the server, so an Inertia visit leaves
  # them out.
  def ssr_props
    return {} if helpers.request.inertia?

    catalog_hash = TranslationRepo.frontend_catalog_hash(I18n.locale) unless I18n.locale == I18n.default_locale
    { i18n: { locale: I18n.locale, catalog_hash: } }
  end

  # Wraps a prop whose keys are data, such as a hash keyed by file path, so the
  # prop transformer leaves them as they are. The transformer only walks hashes
  # and arrays, and the JSON comes from as_json. For example, "test_helper.py"
  # stays "test_helper.py" and doesn't become "testHelper.py".
  RawKeys = Data.define(:value) do
    def as_json(*) = value.as_json
  end

  def raw_keys(value) = RawKeys.new(value)

  # A prop worked out only if the response includes it, so a partial reload
  # that asks for other props skips it. For example,
  # posts: computed { serialize(posts) }. A plain lambda won't work here,
  # because inertia_rails runs it on the controller, so it can't reach the
  # page object's methods. This runs the block on the page object.
  def computed(&block)
    page = self
    -> { page.instance_exec(&block) }
  end

  # A prop left out of every response until a partial reload asks for it by
  # name, such as reply_draft: optional { serialize(draft) }. As with
  # computed, the block runs on the page object.
  def optional(&block)
    page = self
    InertiaRails.optional { page.instance_exec(&block) }
  end

  # A computed prop that stays up to date while the page is open. When one of the
  # streams is broadcast to, as in InertiaRails.broadcast(thread), the browser
  # asks for the prop again with a partial reload. Write its name in camelCase,
  # such as viewerState, because the browser looks the name up among the page's
  # props, and would never find viewer_state.
  def live(*streams, &block)
    page = self
    InertiaRails.live(streams:) { page.instance_exec(&block) }
  end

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
