# Renders the page objects in app/inertia. A controller renders a page with
# render inertia_page: Inertia::About.new (the renderer is added in
# config/initializers/inertia_rails.rb).
module InertiaConcern
  extend ActiveSupport::Concern

  included do
    after_action :never_cache_inertia_responses!

    # Every page renders on the server. A process without an SSR server (see
    # config/puma.rb) renders every page in the browser at once, and doesn't
    # try a connection and report an error.
    inertia_config(ssr_enabled: -> { ENV["DISABLE_INERTIA_SSR"] != "true" })
  end

  private
  # A public page is the same for every signed-out visitor, so Cloudflare
  # caches it for them (cache_public_action! does nothing for anyone else).
  def render_inertia_page(page)
    cache_public_action! if page.public?
    render(**page.render_in(helpers))
  end

  # An Inertia visit gets JSON from the same URL as the HTML page, and the JSON
  # can hold the user's own data. No cache may keep one, whatever the action
  # asked for (such as cache_public_action!).
  def never_cache_inertia_responses!
    return unless request.inertia?

    response.cache_control.replace(private: true, no_store: true)
  end
end
