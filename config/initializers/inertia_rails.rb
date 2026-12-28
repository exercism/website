InertiaRails.configure do |config|
  # Inertia.js v3 reads the first page from a <script> element.
  config.use_script_element_for_initial_page = true

  # Send the empty errors hash, as the Inertia protocol (and InertiaRails 4.0) does.
  config.always_include_errors_hash = true

  # When a deploy changes the Vite build, Inertia reloads the whole page, so
  # old and new JavaScript never run together. This is worked out once at boot,
  # because ViteRuby.digest reads every file under app/javascript.
  config.version = ViteRuby.digest

  # Every page renders on the server (see InertiaConcern). The Puma plugin in
  # config/puma.rb runs the SSR server, built into vite-ssr by
  # bin/vite build --ssr.
  # Tests never render on the server: an empty list means no bundle is found.
  # The tests that check SSR stand in for the server themselves.
  config.ssr_bundle = Rails.env.test? ? [] : Rails.root.join("vite-ssr", "ssr.mjs").to_s

  # A render takes a few milliseconds. If the SSR server is stuck or down, the
  # page falls back to rendering in the browser after a second.
  config.ssr_timeout = 1

  # The gem logs each SSR failure, then calls this in place of reporting it to
  # Rails.error, which nothing here sends on to Sentry. Sentry records the
  # error's cause (such as the timeout) along with it.
  config.on_ssr_error = lambda do |error, page|
    Sentry.capture_exception(
      error,
      tags: { inertia_component: page[:component], inertia_ssr_error_type: error.type }.compact,
      contexts: {
        inertia_ssr: {
          component: page[:component],
          type: error.type,
          hint: error.hint,
          browser_api: error.browser_api,
          stack: error.stack,
          source_location: error.source_location
        }.compact
      }
    )
  end

  # Props reach React with camelCase keys, named as humps' camelizeKeys names
  # them for the esbuild islands, so a component gets the same names in both.
  # Rails' camelize would apply the app's acronyms (see inflections.rb) and
  # turn content_html into contentHTML, where humps gives contentHtml.
  config.prop_transformer = lambda do |props:|
    props.deep_transform_keys do |key|
      key.to_s.gsub(/[-_\s]+(.)?/) { Regexp.last_match(1).to_s.upcase }.sub(/\A./, &:downcase)
    end
  end
end

# inertia_rails adds an after_action to every ActionController::Base
# controller, such as AvatarsController and ActiveStorage's, not only to
# ApplicationController's. It sets an XSRF-TOKEN cookie (and so the session
# cookie) on any response that Rails treats as HTML, which includes an image
# requested with Accept: */* or with no Accept header. A Set-Cookie header
# stops Cloudflare caching a response, and nothing on the site reads the
# cookie, so no controller sets it. A method on the class takes precedence over
# the gem's module, whatever order they load in.
ActiveSupport.on_load(:action_controller_base) do
  private def forgery_protection_header_only? = true
end

# A controller renders a page object from app/inertia with
# render inertia_page: Inertia::Editor.new(solution)
ActiveSupport.on_load(:action_controller_base) do
  ActionController::Renderers.add(:inertia_page) { |page, _options| render_inertia_page(page) }
end

# The SSR server renders each page in the request's locale, so it needs the
# locale and its frontend catalog, as the browser does (see
# app/javascript/inertia/server-render.tsx). They go only to the SSR server,
# which takes them off the page before it writes the page into the HTML. The
# catalog is large, and the browser fetches its own copy from
# frontend_catalog_url.
module InertiaSsrLocale
  def initialize(configuration, page:, cache: nil)
    i18n = { locale: I18n.locale }
    catalog = TranslationRepo.frontend_catalog_json(I18n.locale)
    i18n[:catalog] = InertiaRails::RawJson.new(catalog) if catalog

    super(configuration, page: page.merge(i18n:), cache:)
  end
end
InertiaRails::SSRRenderer.prepend(InertiaSsrLocale)
