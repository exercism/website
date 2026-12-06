# Renders the page objects in app/inertia. A controller renders a page with
# render inertia_page: Inertia::About.new (the renderer is added in
# config/initializers/inertia_rails.rb).
module InertiaConcern
  extend ActiveSupport::Concern

  included do
    after_action :never_cache_inertia_responses!

    # The page being rendered says whether the server renders it. A process
    # without an SSR server (see config/puma.rb) renders every page in the
    # browser at once, and doesn't try a connection and report an error.
    inertia_config(ssr_enabled: lambda {
      ENV["DISABLE_INERTIA_SSR"] != "true" && !!@_inertia_page_object&.ssr?
    })
  end

  private
  def render_inertia_page(page)
    @_inertia_page_object = page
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
