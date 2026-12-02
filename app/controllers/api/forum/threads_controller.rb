class API::Forum::ThreadsController < API::Forum::BaseController
  rate_limit_for_user :forum_threads, max: 5, within: 10.minutes, only: :create
  rate_limit_for_user :forum_deletes, max: 10, within: 1.minute, only: :destroy
  before_action -> { use_thread!(params[:id]) }, only: :destroy

  def create
    category = ::Forum::Category.visible_to(current_user).find_by(id: params[:category_id])
    return render_404(:forum_category_not_found) if category.nil?

    thread = ::Forum::Thread::Create.(
      current_user, category, params[:title], params[:content_markdown], tag_names: params[:tag_names] || []
    )

    render json: { thread: ::Forum::SerializeThread.(thread) }, status: :created
  end

  def destroy = delete_thread!(@thread)
end
