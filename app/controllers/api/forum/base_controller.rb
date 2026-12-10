# The base for the forum's JSON endpoints. Every write the forum's pages make
# goes through them, and so do the things that aren't a page visit. They are
# never cached, apart from the list of tracks. They need a signed-in user, apart
# from a post's edit history, the view beacon, the quick search, the list of
# tracks and a track's exercises.
class API::Forum::BaseController < API::BaseController
  prepend_before_action :disable_caching!

  # full_messages are whole sentences in the user's locale, such as "Your post
  # is too long", for the forum to show as they are.
  rescue_from ActiveRecord::RecordInvalid do |e|
    render_400(:failed_validations, errors: e.record.errors.as_json, full_messages: e.record.errors.full_messages)
  end
  rescue_from ::Forum::ThreadLockedError, with: -> { render_403(:forum_thread_locked) }
  rescue_from ::Forum::ThreadDeletedError, with: -> { render_403(:forum_thread_deleted) }
  rescue_from ::Forum::PostNotInThreadError, with: -> { render_400(:forum_post_not_in_thread) }
  rescue_from ::Forum::CategoryModeratorsOnlyError, with: -> { render_403(:forum_category_moderators_only) }
  rescue_from ::Forum::PostDeletedError, with: -> { render_400(:forum_post_deleted) }
  rescue_from ::Forum::PostPendingModerationError, with: -> { render_400(:forum_post_pending_moderation) }

  private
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
  # its existence stays private. So are deleted threads, and what deleted
  # posts said, to everyone but moderators.
  def use_thread!(id = params[:thread_id])
    @thread = ::Forum::Thread.includes(:track, :exercise).find_by(id:)
    render_404(:forum_thread_not_found) unless @thread&.visible_to?(current_user)
  end

  def use_post!
    @post = ::Forum::Post.includes(:thread).find_by(id: params[:post_id] || params[:id])
    render_404(:forum_post_not_found) unless @post&.content_visible_to?(current_user)
  end

  # Deleting the opening post deletes the thread, so both delete endpoints come
  # here. The response has the thread, and the client takes its author to the
  # thread's category, because the author can no longer see the thread.
  def delete_thread!(thread)
    return render_403(:forum_thread_has_replies) if author_blocked_by_replies?(thread)
    return render_403(:forum_thread_not_deletable) unless thread.deletable_by?(current_user)

    ::Forum::Thread::Delete.(thread)
    render json: { thread: ::Forum::SerializeThread.(thread.reload) }
  end

  def author_blocked_by_replies?(thread)
    thread.user_id == current_user.id && thread.replied_to_by_others? && !::Forum.moderator?(current_user)
  end
end
