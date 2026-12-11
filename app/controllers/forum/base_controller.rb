# The base for the forum's pages. Anyone can read them, so a controller that
# needs a user asks for one with authenticate_user! and ensure_onboarded!.
# Each page is a page object in app/inertia/forum.
class Forum::BaseController < ApplicationController
  include ScalarParams

  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!
  before_action :ensure_forum_available!

  # The forum's React components translate their text with useAppTranslation,
  # which can only render English on the server until
  # https://github.com/exercism/website/issues/13260 is fixed. A page in
  # another locale renders in the browser, so the server never sends English
  # text that the browser would then replace.
  inertia_config(ssr_enabled: -> { ENV["DISABLE_INERTIA_SSR"] != "true" && I18n.locale == I18n.default_locale })

  private
  def ensure_forum_available!
    render_404 unless ::Forum.available_to?(current_user)
  end

  # Nothing purges these pages, so a signed-out visitor's copy can be this old.
  # cache_public_action! does nothing for a signed-in user, so pages with their
  # data, or with restricted categories' content, are never public.
  def cache_public_page!
    cache_public_action!(edge_ttl: 10.minutes) unless request.inertia?
  end

  # A thread in a category the user can't see is reported as missing, so that
  # its existence stays private.
  def use_thread!(id = params[:thread_id])
    @thread = Forum::Thread.includes(:track, :exercise, :first_post_status, user: :profile,
      last_post_user: :profile, resolution_post: { user: :profile }, resolution_marked_by: :profile).find_by(id:)
    render_404 unless @thread&.visible_to?(current_user)
  end
end
