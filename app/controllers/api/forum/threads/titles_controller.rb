class API::Forum::Threads::TitlesController < API::Forum::BaseController
  before_action :use_thread!
  rate_limit_for_user :forum_edits, max: 5, within: 1.minute

  def update
    return render_403(:forum_thread_title_not_editable) unless @thread.title_editable_by?(current_user)

    ::Forum::Thread::UpdateTitle.(@thread, string_param(:title).to_s.strip, actor: current_user)
    render json: { thread: ::Forum::SerializeThread.(@thread.reload) }
  end
end
