# The base for the forum's pages. Anyone can read them, so a controller that
# needs a user asks for one with authenticate_user! and ensure_onboarded!.
class Forum::BaseController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!
  before_action :keep_inertia_response_private!

  inertia_share do
    {
      viewer: Forum::SerializeViewer.(current_user),
      new_thread: InertiaRails.optional { new_thread_props }
    }
  end

  rescue_from ActiveRecord::RecordInvalid do |e|
    redirect_back_with_errors!(e.record.errors.to_hash(true).transform_values(&:first))
  end
  rescue_from Forum::ThreadClosedError, with: -> { redirect_back_with_error!(:thread_closed) }
  rescue_from Forum::PostNotInThreadError, with: -> { redirect_back_with_error!(:post_not_in_thread) }
  rescue_from Forum::ThreadDeletedError, with: -> { redirect_back_with_error!(:thread_deleted) }
  rescue_from Forum::PostDeletedError, with: -> { redirect_back_with_error!(:post_deleted) }

  # Devise answers an XHR with a 401, which Inertia has no page for.
  def authenticate_user!(opts = {})
    return super if user_signed_in? || !request.inertia?

    store_return_location!
    inertia_location new_user_session_path
  end

  def ensure_onboarded!
    return if current_user.onboarded?

    store_return_location!
    inertia_location user_onboarding_path
  end

  private
  # A write can't be returned to, so the user comes back to the page they sent it from.
  def store_return_location! = store_location_for(:user, request.get? ? request.fullpath : request.referer)

  # An Inertia visit to a page's URL gets JSON, and Cloudflare doesn't vary on
  # its headers. If the JSON were cached, it could be served as the page.
  def keep_inertia_response_private!
    response.headers["Cache-Control"] = "private, no-store" if request.inertia?
  end

  # Nothing purges these pages, so a signed-out visitor's copy can be this old.
  # cache_public_action! does nothing for a signed-in user, so pages with their
  # data, or with staff-only content, are never public.
  def cache_public_page!
    cache_public_action!(edge_ttl: 10.minutes) unless request.inertia?
  end

  # A thread in a staff-only category is reported as missing to everyone
  # else, so that its existence stays private. So is a deleted thread, to
  # everyone but staff.
  def use_thread!(id = params[:thread_id])
    @thread = Forum::Thread.includes(:category, :tags, :solution_post, user: :profile, last_post_user: :profile).find_by(id:)
    render_404 unless @thread&.visible_to?(current_user)
  end

  # Deleting the opening post deletes the thread, so both delete routes come
  # here. The author can no longer see the thread, so they go to its category.
  def delete_thread!(thread)
    return redirect_back_with_error!(:thread_has_replies) if thread.user_id == current_user.id && thread.replied_to_by_others?
    return redirect_back_with_error!(:thread_not_deletable) unless thread.deletable_by?(current_user)

    Forum::Thread::Delete.(thread)
    redirect_to category_page_path(thread.category)
  end

  def category_page_path(category)
    return forum_category_path(category.slug) unless category.parent

    forum_subcategory_path(category.parent.slug, category.slug)
  end

  # The user's unread and new markers for the page's threads.
  def thread_states
    return {} unless user_signed_in?

    Forum::Thread::RetrieveStatesForUser.(current_user, threads.map(&:id))
  end

  # What the composer needs to write a new thread.
  def new_thread_props
    {
      categories: -> { visible_categories },
      tag_suggestions: -> { Forum::Tag.most_used.pluck(:name) },
      draft: -> { Forum::SerializeDraft.(Forum::Draft.find_by(user: current_user, key: Forum::Draft::NEW_THREAD_KEY)) }
    }
  end

  def visible_categories = Forum::SerializeCategories.(Forum::Category.visible_to(current_user))
  def popular_tags = Forum::SerializeTags.(Forum::Tag.most_used.limit(20))

  def reply_draft = Forum::SerializeDraft.(Forum::Draft.find_by(user: current_user, key: Forum::Draft.reply_key(@thread)))

  def thread_order = params[:order] == "top" ? :top : :latest

  # The browser loads the URL in full, because Inertia can't show our error page.
  def render_404
    return super unless request.inertia?
    return inertia_location(request.fullpath) if request.get?

    redirect_back_with_error!(:not_found)
  end

  def render_rate_limited!
    return super unless request.inertia?
    return inertia_location(request.fullpath) if request.get?

    redirect_back_with_error!(:rate_limited)
  end

  def redirect_back_with_error!(type) = redirect_back_with_errors!({ base: t("forum.errors.#{type}") })

  def redirect_back_with_errors!(errors)
    redirect_back_or_to forum_root_path, inertia: { errors: }
  end
end
