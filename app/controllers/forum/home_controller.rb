class Forum::HomeController < Forum::BaseController
  DESCRIPTION = "Ask questions, share what you're learning and talk with the Exercism community.".freeze

  before_action :authenticate_user!, if: :filter
  before_action :cache_public_page!
  inertia_ssr!

  def index
    render_inertia "Forum/Home/Index", props: {
      meta: forum_meta("Forum", description: DESCRIPTION),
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
