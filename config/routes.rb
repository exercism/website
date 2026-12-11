require 'sidekiq/web'
require 'sidekiq-scheduler/web'

Rails.application.routes.draw do
  use_doorkeeper do
    skip_controllers :applications, :authorized_applications
  end
  mount ActionCable.server => '/cable'
  authenticate :user, ->(user) { user.admin? } do
    mount Sidekiq::Web => '/sidekiq'
  end

  draw(:api)
  draw(:spi)

  get "/en", to: redirect("/", status: 301)
  get "/en/*path", format: false, to: redirect(status: 301) { |params, req|
    ["/#{params[:path]}", req.query_string.presence].compact.join("?")
  }

  scope "(:locale)", constraints: { locale: LOCALE_ROUTE_CONSTRAINT } do
    draw(:website)
  end

  # The URL of a category's thread list, with its track and exercise or its
  # language, such as forum_category_path(category, track:, exercise:, order: "top")
  # or forum_category_path(category, language: "pt-BR"). The option isn't called
  # locale, because that is the locale prefix of the URL. Without a
  # category it is the list of all threads. Rails doesn't allow direct inside a
  # scope, so this is outside the locale scope, and the routes it uses are
  # inside it, so its URLs carry the locale.
  direct :forum_category do |category, options = {}|
    options = options.symbolize_keys
    segments = Forum.list_path_segments(
      category, track: options.delete(:track), exercise: options.delete(:exercise), locale: options.delete(:language)
    )
    route = segments.any? ? "forum_list" : "forum_root"
    { use_route: route, **%i[category first second third].zip(segments).to_h, **options }
  end

  # Links into the forum from the rest of the site. Until the forum opens
  # (Site::Settings.forum_enabled?), they go to the old forum on Discourse,
  # where each imported thread has the same slug and id. Use the _url helpers,
  # because a _path helper drops the old forum's host.
  direct :forum_link do
    Site::Settings.forum_enabled? ? { use_route: "forum_root" } : "https://forum.exercism.org"
  end

  direct :forum_thread_link do |slug, id|
    if Site::Settings.forum_enabled?
      { use_route: "forum_thread", slug:, id: }
    else
      "https://forum.exercism.org/t/#{slug}/#{id}"
    end
  end

  draw(:website_en)
  draw(:special)
end
