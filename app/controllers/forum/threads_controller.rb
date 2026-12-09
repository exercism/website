class Forum::ThreadsController < Forum::BaseController
  before_action :use_list!, only: :index
  before_action :redirect_query_filters!, only: :index

  # The personal lists (unread, new and "mine") are for signed-in users.
  before_action :authenticate_user!, if: -> { action_name == "new" || (action_name == "index" && personal_list?) }
  before_action :ensure_onboarded!, only: :new

  before_action -> { use_thread!(params[:id]) }, only: :show
  before_action :redirect_to_canonical_slug!, only: :show
  before_action :cache_public_page!, only: %i[index show]

  # The one list of threads, at /forum and /forum/<category>/... (see
  # Forum::ResolveListPath). The category, area, track and exercise are in the
  # path, and the "mine", status and sort choices are in the query string.
  def index
    render inertia_page: Inertia::Forum::Threads.new(
      current_user,
      category: @category, track: @track, exercise: @exercise,
      order: params[:order] == "top" ? :top : :latest, page: params[:page],
      mine:, status:, filter:
    )
  end

  # The lists used to be at /forum/c/<category>/<area>?track=<track>.
  def redirect_old_list
    slug = Forum::FORMER_CATEGORY_SLUGS.fetch(params[:slug], params[:slug])
    category = Forum::Category.from_path([slug, params[:subslug]].compact.join("/"))
    return render_404 unless category&.visible_to?(current_user)

    redirect_to forum_category_path(category, kept_query.merge(track: params[:track], exercise: params[:exercise])),
      status: :moved_permanently
  end

  # A category's slug changed, as Bugs and problems became Bugs, problems and
  # questions at /forum/support. Its old URLs, such as
  # /forum/bugs-and-problems/translation/ruby?order=top, go to the new ones.
  def redirect_former_slug
    path = [forum_root_path, Forum::FORMER_CATEGORY_SLUGS.fetch(params[:category]), params[:rest]].compact.join("/")
    path = "#{path}?#{request.query_string}" if request.query_string.present?
    redirect_to path, status: :moved_permanently
  end

  def show
    render inertia_page: Inertia::Forum::Thread.new(
      current_user, @thread, page: params[:page], post_number: params[:post_number]
    )
  end

  # The track and exercise slugs prefill the composer, so that a track's or an
  # exercise's page can link to a new thread about it.
  def new
    render inertia_page: Inertia::Forum::NewThread.new(
      current_user,
      category_id: params[:category].presence,
      track_slug: params[:track].presence,
      exercise_slug: params[:exercise].presence
    )
  end

  private
  def use_list!
    return if params[:category].blank?

    list = Forum::ResolveListPath.(params.values_at(:category, :first, :second, :third).compact)
    return render_404 unless list&.category&.visible_to?(current_user)

    @category = list.category
    @track = list.track
    @exercise = list.exercise
  end

  # The track and exercise used to be in the query string. A track only
  # applies to a category about tracks, so forum_category_path drops it
  # anywhere else.
  def redirect_query_filters!
    return unless params.key?(:track) || params.key?(:exercise)

    redirect_to forum_category_path(@category, kept_query.merge(
      track: @track || params[:track], exercise: @exercise || params[:exercise]
    )), status: :moved_permanently
  end

  # The choices that stay in the query string, such as the order and the page.
  def kept_query = request.query_parameters.except("track", "exercise").symbolize_keys

  memoize
  def mine = params[:mine].to_s.split(",").uniq & Forum::Thread::Filter::MINE

  def status = params[:status].presence_in(Forum::Thread::Filter::STATUSES)
  def filter = params[:filter].presence_in(Forum::Thread::Filter::PERSONAL_FILTERS)
  def personal_list? = filter.present? || mine.any?

  # The slug is only there for people. Old and mistyped ones go to the real one.
  def redirect_to_canonical_slug!
    return if params[:slug] == @thread.slug

    redirect_to [forum_thread_path(@thread.slug, @thread), params[:post_number]].compact.join("/"), status: :moved_permanently
  end
end
