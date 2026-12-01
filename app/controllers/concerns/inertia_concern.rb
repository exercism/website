module InertiaConcern
  extend ActiveSupport::Concern

  included do
    # Inertia sends this token back as X-CSRF-Token on requests that change
    # something (see app/javascript/inertia/csrf.ts). Signing in or out changes
    # it, so every Inertia response carries the current one.
    inertia_share csrfToken: -> { form_authenticity_token }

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
        next false if only.any? && only.exclude?(action_name)
        next false if except.include?(action_name)

        condition ? instance_exec(&condition) : true
      })
    end
  end

  private
  # An Inertia visit gets JSON from the same URL as the HTML page, and carries
  # the user's CSRF token. No cache may keep one, whatever the action asked for
  # (such as cache_public_action!).
  def never_cache_inertia_responses!
    return unless request.inertia?

    response.cache_control.replace(private: true, no_store: true)
  end

  # inertia_rails sets an XSRF-TOKEN cookie on every HTML response unless this
  # returns true. A Set-Cookie header stops Cloudflare caching a page, so the
  # site never sets the cookie, and Inertia sends the token from the
  # csrf-token meta tag instead.
  def forgery_protection_header_only? = true

  # Renders a React page from app/javascript/pages inside the full site layout.
  # stylesheets are the ones a HAML view would load with require_stylesheet.
  # The page sets its own head tags with PageHead, from a prop built by page_meta.
  def render_inertia(component, props: {}, stylesheets: [])
    render inertia: component, props:, layout: "inertia", view_data: { stylesheets: }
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
