# Moderators move replies out of a thread with this (see Forum::Thread::MovePosts).
# `to` is either { thread_id } for the end of another thread, or { title,
# category_id } for a new thread. The response has the destination thread, and
# the number of the first moved post in it, which the browser visits. The browser
# builds the post's URL, so it keeps the page's locale prefix.
class API::Forum::Threads::MovesController < API::Forum::BaseController
  before_action :use_thread!
  before_action :ensure_moderator!

  rescue_from ::Forum::OpeningPostNotMovableError, with: -> { render_400(:forum_opening_post_not_movable) }
  rescue_from ::Forum::MoveToSameThreadError, with: -> { render_400(:forum_move_to_same_thread) }

  def create
    destination = find_destination
    return if performed?

    destination = ::Forum::Thread::MovePosts.(@thread, post_ids, destination)
    render json: { thread: ::Forum::SerializeThread.(destination), post_number: first_moved_number(destination) }
  end

  private
  def post_ids = Array(params[:post_ids]).map(&:to_i)
  def to = params[:to].is_a?(ActionController::Parameters) ? params[:to] : ActionController::Parameters.new

  def find_destination
    return find_thread if to.key?(:thread_id)

    category = ::Forum::Category.find_by(key: to[:category_id])
    return render_404(:forum_category_not_found) unless category&.visible_to?(current_user)

    ::Forum::Thread.new(title: to[:title].to_s.strip, category:)
  end

  def find_thread
    thread = ::Forum::Thread.find_by(id: to[:thread_id])
    thread&.visible_to?(current_user) ? thread : render_404(:forum_thread_not_found)
  end

  def first_moved_number(destination) = destination.posts.where(id: post_ids).minimum(:number)
end
