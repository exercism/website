module InertiaHelper
  # The page's own CSS (its CSS modules) and its JavaScript chunk. Vite's tags
  # for the entrypoint only cover the entrypoint, which loads the page's chunk
  # once it runs, and only then adds the chunk's CSS. A page rendered on the
  # server would paint without its styles until then, with its icons drawn at
  # full width. These tags let the browser fetch both with the entrypoint, and
  # the stylesheets hold back the first paint until they have arrived. Vite
  # skips any stylesheet already on the page, so nothing loads twice.
  #
  # The Vite dev server adds a page's CSS from JavaScript, so in development
  # this has nothing to add.
  def inertia_page_asset_tags
    return if ViteRuby.instance.dev_server_running?

    entries = ViteRuby.instance.manifest.resolve_entries("~/pages/#{inertia_page[:component]}.tsx")
    preloads = (entries[:imports] + entries[:scripts]).uniq.map do |path|
      tag.link(rel: "modulepreload", href: path_to_asset(path), as: "script", crossorigin: "anonymous")
    end
    stylesheets = entries[:stylesheets].map { |path| stylesheet_link_tag(path, extname: false) }

    safe_join(stylesheets + preloads, "\n")
  end
end
