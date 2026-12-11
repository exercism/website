# Moderators move replies out of a thread with this (see Forum::Thread::MovePosts).
# `to` is either { thread_id } for the end of another thread, or { title,
# category_id } for a new thread. The response has the destination thread, and
# the number of the first moved post in it, which the browser visits. The browser
# builds the post's URL, so it keeps the page's locale prefix.
class API::Forum::Threads::MovesController < API::Forum::BaseController
  before_action :use_thread!
  before_action :ensure_moderator!
  before_action :use_to_thread!

  rescue_from ::Forum::OpeningPostNotMovableError, with: -> { render_400(:forum_opening_post_not_movable) }
  rescue_from ::Forum::MoveToSameThreadError, with: -> { render_400(:forum_move_to_same_thread) }

  def create
    to_thread = ::Forum::Thread::MovePosts.(post_ids, @thread, @to_thread)
    render json: { thread: ::Forum::SerializeThread.(to_thread), post_number: first_moved_number(to_thread) }
  end

  private
  def post_ids = Array(params[:post_ids]).map(&:to_i)
  def to = params[:to].is_a?(ActionController::Parameters) ? params[:to] : ActionController::Parameters.new

  def use_to_thread!
    return use_existing_to_thread! if to.key?(:thread_id)

    category = ::Forum::Category.find_by(key: to[:category_id])
    return render_404(:forum_category_not_found) unless category&.visible_to?(current_user)

    @to_thread = ::Forum::Thread.new(title: to[:title].to_s.strip, category:)
  end

  def use_existing_to_thread!
    @to_thread = ::Forum::Thread.find_by(id: to[:thread_id])
    render_404(:forum_thread_not_found) unless @to_thread&.visible_to?(current_user)
  end

  def first_moved_number(to_thread) = to_thread.posts.where(id: post_ids).minimum(:number)
end
