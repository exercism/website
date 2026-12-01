class Forum::HomeController < Forum::BaseController
  before_action :authenticate_user!, if: :filter
  before_action :cache_public_page!

  def index
    render inertia: "Forum/Home/Index", props: {
      threads: -> { SerializePaginatedCollection.(threads, serializer: Forum::SerializeThreads) },
      thread_states: -> { thread_states },
      categories: -> { visible_categories },
      tags: -> { popular_tags },
      order: thread_order,
      filter:
    }
  end

  private
  memoize
  def threads
    return Forum::Thread::RetrieveForUser.(current_user, filter, page: params[:page]) if filter

    Forum::Thread::Retrieve.(order: thread_order, page: params[:page])
  end

  def filter = params[:filter].presence_in(%w[unread new])
end
