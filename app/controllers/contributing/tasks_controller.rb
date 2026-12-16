module Contributing
  class TasksController < ApplicationController
    include ScalarParams

    skip_before_action :authenticate_user!
    skip_before_action :ensure_onboarded!
    before_action :authenticate_user!, if: -> { mine.present? }

    # The page's React components translate their text with useAppTranslation,
    # which can only render English on the server until
    # https://github.com/exercism/website/issues/13260 is fixed (see
    # Forum::BaseController).
    inertia_config(ssr_enabled: -> { ENV["DISABLE_INERTIA_SSR"] != "true" && I18n.locale == I18n.default_locale })

    # A signed-out visitor's copy can be this old. cache_public_action! does
    # nothing for a signed-in user.
    before_action -> { cache_public_action!(edge_ttl: 10.minutes) unless request.inertia? }

    def index
      render inertia_page: Inertia::Contributing::Tasks.new(
        current_user,
        page: number_param(:page),
        mine:,
        waiting_on: find_user(:waiting_on),
        person: find_user(:person),
        repo: string_param(:repo).presence,
        track: string_param(:track).presence&.then { |slug| Track.find_by(slug:) }
      )
    end

    private
    def mine = string_param(:mine)&.to_sym&.presence_in(::Task::Filter::MINE)

    def find_user(key)
      handle = string_param(key).presence
      handle && User.find_by(handle:)
    end
  end
end
