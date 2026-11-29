# GET /threads is public, unless it has ?filter=unread|new, which lists one
# user's threads. That URL is only ever answered privately.
class API::Forum::ThreadsController < API::Forum::PublicBaseController
  # Prepended so that a 401 from creating a thread isn't cacheable either.
  prepend_before_action :disable_caching!, only: :create
  before_action :authenticate_user!, only: :create
  before_action :ensure_onboarded!, only: :create
  rate_limit_for_user :forum_threads, max: 5, within: 10.minutes, only: :create
  before_action :use_category!, only: :index
  before_action :use_tag!, only: :index

  rescue_from ActiveRecord::RecordInvalid do |e|
    render_400(:failed_validations, errors: e.record.errors.as_json)
  end

  def index
    return index_for_user if params[:filter].present?

    threads = ::Forum::Thread::Retrieve.(
      category: @category, tag: @tag, order: params[:order], page: params[:page],
      include_staff_only: staff_only_content?
    )

    staff_only_content? ? disable_caching! : cache_publicly!(TTL)
    render json: SerializePaginatedCollection.(threads, serializer: ::Forum::SerializeThreads)
  end

  def show
    thread = ::Forum::Thread.includes(:category, :tags, :solution_post, user: :profile,
      last_post_user: :profile).find_by(id: params[:id])
    return render_thread_not_found! if thread.nil?

    unless thread.category.public?
      disable_caching!
      authenticate_user
      return render_thread_not_found! unless ::Forum.staff?(current_user)
    end

    posts = ::Forum::Post::RetrieveForThread.(thread, page: params[:page], post_number: params[:post_number])

    cache_publicly!(TTL) if thread.category.public?
    render json: {
      thread: ::Forum::SerializeThread.(thread),
      posts: ::Forum::SerializePosts.(posts),
      meta: {
        current_page: posts.current_page,
        total_count: posts.total_count,
        total_pages: posts.total_pages
      }
    }
  end

  def create
    category = ::Forum::Category.find_by(id: params[:category_id])
    return render_404(:forum_category_not_found) unless category&.visible_to?(current_user)

    thread = ::Forum::Thread::Create.(
      current_user, category, params[:title], params[:content_markdown], tag_names: params[:tag_names] || []
    )

    render json: {
      thread: ::Forum::SerializeThread.(thread),
      post: ::Forum::SerializePost.(thread.first_post)
    }, status: :created
  end

  private
  def index_for_user
    disable_caching!
    authenticate_user!
    return if performed?
    return render_400(:forum_invalid_filter) unless %w[unread new].include?(params[:filter])

    threads = ::Forum::Thread::RetrieveForUser.(current_user, params[:filter], page: params[:page])
    render json: SerializePaginatedCollection.(threads, serializer: ::Forum::SerializeThreads)
  end

  def render_thread_not_found!
    disable_caching!
    render_404(:forum_thread_not_found)
  end

  TTL = 1.minute
  private_constant :TTL
end
