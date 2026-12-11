# The base for the forum's JSON endpoints. Every write the forum's pages make
# goes through them, and so do the things that aren't a page visit. They are
# never cached, apart from the list of tracks. They need a signed-in user, apart
# from a post's edit history, the view beacon, the quick search, the list of
# tracks and a track's exercises.
class API::Forum::BaseController < API::BaseController
  include ScalarParams

  prepend_before_action :disable_caching!
  prepend_before_action :ensure_forum_available!

  # full_messages are whole sentences in the user's locale, such as "Your post
  # is too long", for the forum to show as they are.
  rescue_from ActiveRecord::RecordInvalid do |e|
    render_400(:failed_validations, errors: e.record.errors.as_json, full_messages: e.record.errors.full_messages)
  end
  rescue_from ::Forum::ThreadLockedError, with: -> { render_403(:forum_thread_locked) }
  rescue_from ::Forum::PostNotInThreadError, with: -> { render_400(:forum_post_not_in_thread) }
  rescue_from ::Forum::CategoryModeratorsOnlyError, with: -> { render_403(:forum_category_moderators_only) }
  rescue_from ::Forum::PostDeletedError, with: -> { render_400(:forum_post_deleted) }
  rescue_from ::Forum::PostPendingModerationError, with: -> { render_400(:forum_post_pending_moderation) }

  private
  # This runs before authentication, so that a signed-out request gets the
  # same 404 as anyone else's, so it finds the user from the token itself.
  def ensure_forum_available!
    authenticate_user
    render_404 unless ::Forum.available_to?(current_user)
  end

  # Moderators have no forum limits (the site-wide 60 requests a minute for
  # each user still applies). They are trusted, and Exercism's own automation,
  # which can reply to many threads in one go, acts as a moderator. See also
  # the Rack::Attack throttle in config/initializers/rack_attack.rb.
  def enforce_rate_limit_for_user!(name, max:, within:)
    return if name && ::Forum.moderator?(current_user)

    super
  end

  def ensure_moderator!
    render_403(:forum_moderator_required) unless ::Forum.moderator?(current_user)
  end

  def disable_caching!
    response.headers["Cache-Control"] = "private, no-store"
  end

  # A thread in a category the user can't see is reported as missing, so that
  # its existence stays private. So is a deleted opening post.
  def use_thread!(id = params[:thread_id])
    @thread = ::Forum::Thread.includes(:track, :exercise).find_by(id:)
    render_404(:forum_thread_not_found) unless @thread&.visible_to?(current_user)
  end

  def use_post!
    @post = ::Forum::Post.includes(:thread).find_by(id: params[:post_id] || params[:id])
    render_404(:forum_post_not_found) unless @post&.content_visible_to?(current_user)
  end
end
