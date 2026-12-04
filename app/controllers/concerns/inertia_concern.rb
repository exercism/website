module InertiaConcern
  extend ActiveSupport::Concern

  included do
    after_action :never_cache_inertia_responses!
  end

  class_methods do
    # Turns on server-side rendering for this controller's Inertia pages.
    # only: and except: name actions. A public page (one a signed-out visitor
    # can reach) calls this with no condition, so it renders on the server for
    # every visitor. if: is a condition evaluated in the controller, and is only
    # for pages that are not public.
    def inertia_ssr!(only: nil, except: nil, if: nil)
      only = Array(only).map(&:to_s)
      except = Array(except).map(&:to_s)
      condition = binding.local_variable_get(:if)

      inertia_config(ssr_enabled: lambda {
        # A process without an SSR server (see config/puma.rb) renders in the
        # browser at once, and doesn't try a connection and report an error.
        next false if ENV["DISABLE_INERTIA_SSR"] == "true"
        next false if only.any? && only.exclude?(action_name)
        next false if except.include?(action_name)

        condition ? instance_exec(&condition) : true
      })
    end
  end

  private
  # An Inertia visit gets JSON from the same URL as the HTML page, and the JSON
  # can hold the user's own data. No cache may keep one, whatever the action
  # asked for (such as cache_public_action!).
  def never_cache_inertia_responses!
    return unless request.inertia?

    response.cache_control.replace(private: true, no_store: true)
  end

  # Renders a React page from app/javascript/pages inside the full site layout.
  # stylesheets are the ones a HAML view would load with require_stylesheet.
  # The page sets its own head tags with PageHead, from a prop built by page_meta.
  # loader is what the layout shows while a page that isn't rendered on the
  # server loads in the browser, as arguments for render (such as a partial
  # and its locals). Without one, it shows a spinner.
  def render_inertia(component, props: {}, stylesheets: [], loader: nil)
    render inertia: component, props:, layout: "inertia", view_data: { stylesheets:, loader: }
  end

  # The values for a page's head tags (see app/javascript/inertia/PageHead.tsx),
  # worked out by the same helpers as layouts/_page_meta_tags.html.haml. Each
  # argument matches a content_for a HAML view would set, and defaults to what
  # the helper uses when the view sets nothing.
  def page_meta(title: nil, description: nil, canonical_url: nil, image_url: nil)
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

  def inertia_raw_keys(value) = value.nil? ? nil : RawKeys.new(value)

  # Every string under a locale scope, as a hash for props. The English strings
  # give the list of keys, and each one goes through t() on its own in the
  # current locale. A key missing from a translation behaves as it does in a
  # HAML view: it isn't replaced with English, and the backend reports it to
  # Sentry.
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
