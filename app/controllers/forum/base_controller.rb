# The base for the forum's pages. Anyone can read them, so a controller that
# needs a user asks for one with authenticate_user! and ensure_onboarded!.
# Each page is a page object in app/inertia/forum.
class Forum::BaseController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!

  private
  # Nothing purges these pages, so a signed-out visitor's copy can be this old.
  # cache_public_action! does nothing for a signed-in user, so pages with their
  # data, or with staff-only content, are never public.
  def cache_public_page!
    cache_public_action!(edge_ttl: 10.minutes) unless request.inertia?
  end

  # A thread in a staff-only category is reported as missing to everyone
  # else, so that its existence stays private. So is a deleted thread, to
  # everyone but moderators.
  def use_thread!(id = params[:thread_id])
    @thread = Forum::Thread.includes({ category: :parent }, :track, :exercise, :resolution_post, user: :profile,
      last_post_user: :profile).find_by(id:)
    render_404 unless @thread&.visible_to?(current_user)
  end
end
