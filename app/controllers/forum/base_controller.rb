# The base for the forum's pages. Anyone can read them, so a controller that
# needs a user asks for one with authenticate_user! and ensure_onboarded!.
class Forum::BaseController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!

  inertia_share do
    {
      viewer: Forum::SerializeViewer.(current_user),
      new_thread: InertiaRails.optional { new_thread_props }
    }
  end

  private
  # Nothing purges these pages, so a signed-out visitor's copy can be this old.
  # cache_public_action! does nothing for a signed-in user, so pages with their
  # data, or with staff-only content, are never public.
  def cache_public_page!
    cache_public_action!(edge_ttl: 10.minutes) unless request.inertia?
  end

  # The head tags for a forum page. A page's canonical URL is its path without
  # the query string, so ?page= and ?order= don't make duplicates. Search
  # passes nil, because its URLs hold whatever a visitor typed.
  def forum_meta(title, description: nil, canonical_path: request.path)
    page_meta(
      title: "#{title} | Exercism",
      description:,
      canonical_url: canonical_path && "#{request.base_url}#{canonical_path}"
    )
  end

  # A thread in a staff-only category is reported as missing to everyone
  # else, so that its existence stays private. So is a deleted thread, to
  # everyone but moderators.
  def use_thread!(id = params[:thread_id])
    @thread = Forum::Thread.includes({ category: :parent }, :track, :exercise, :resolution_post, user: :profile,
      last_post_user: :profile).find_by(id:)
    render_404 unless @thread&.visible_to?(current_user)
  end

  # The user's unread and new markers for the page's threads.
  def thread_states
    return {} unless user_signed_in?

    Forum::Thread::RetrieveStatesForUser.(current_user, threads.map(&:id))
  end

  # What the composer needs to write a new thread.
  def new_thread_props
    {
      categories: -> { Forum::SerializeCategories.(Forum::Category.visible_to(current_user).accepting_threads_from(current_user)) },
      tracks: -> { serialize_tracks },
      draft: -> { Forum::SerializeDraft.(Forum::Draft.find_by(user: current_user, key: Forum::Draft::NEW_THREAD_KEY)) }
    }
  end

  def visible_categories = Forum::SerializeCategories.(Forum::Category.visible_to(current_user))
  def serialize_tracks = Forum::SerializeTracks.(Track.active.order(:title))

  def reply_draft = Forum::SerializeDraft.(Forum::Draft.find_by(user: current_user, key: Forum::Draft.reply_key(@thread)))

  def thread_order = params[:order] == "top" ? :top : :latest
end
