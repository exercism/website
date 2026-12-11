class Forum::ThreadsController < Forum::BaseController
  before_action :use_list!, only: :index

  # The personal lists (unread, new and "mine") are for signed-in users.
  before_action :authenticate_user!, if: -> { action_name == "new" || (action_name == "index" && personal_list?) }
  before_action :ensure_onboarded!, only: :new

  before_action -> { use_thread!(params[:id]) }, only: :show
  before_action :redirect_to_canonical_slug!, only: :show
  # A forum email's Unwatch link carries the reader's own token (see
  # Inertia::Forum::Thread), so that page is never cached.
  before_action :cache_public_page!, only: %i[index show], unless: -> { params.key?(:unwatch) }

  # The one list of threads, at /forum and /forum/<category>/... (see
  # Forum::ResolveListPath). The category, area, track and exercise (or
  # locale) are in the path, and the "mine", status and sort choices are in
  # the query string.
  def index
    render inertia_page: Inertia::Forum::Threads.new(
      current_user,
      category: @category, track: @track, exercise: @exercise, locale: @locale,
      order: params[:order] == "top" ? :top : :latest, page: number_param(:page),
      mine:, status:, filter:
    )
  end

  def show
    render inertia_page: Inertia::Forum::Thread.new(
      current_user, @thread, page: number_param(:page), post_number: number_param(:post_number),
      unwatch_token: string_param(:unwatch)
    )
  end

  # The track and exercise slugs prefill the composer, so that a track's or an
  # exercise's page can link to a new thread about it. The locale does the
  # same for a language's list of Translation threads.
  def new
    render inertia_page: Inertia::Forum::NewThread.new(
      current_user,
      category_id: string_param(:category).presence,
      track_slug: string_param(:track).presence,
      exercise_slug: string_param(:exercise).presence,
      locale: string_param(:locale).presence_in(Forum::THREAD_LOCALES)
    )
  end

  private
  def use_list!
    return if params[:category].blank?

    list = Forum::ResolveListPath.(params.values_at(:category, :first, :second, :third).compact)
    return render_404 unless list&.category&.visible_to?(current_user)
    return redirect_to_current_list(list) if list.old_slug

    @category = list.category
    @track = list.track
    @exercise = list.exercise
    @locale = list.locale
  end

  def redirect_to_current_list(list)
    redirect_to forum_category_path(
      list.category, track: list.track, exercise: list.exercise, language: list.locale, **request.query_parameters
    ), status: :moved_permanently
  end

  memoize
  def mine = string_param(:mine).to_s.split(",").uniq & Forum::Thread::Filter::MINE

  def status = string_param(:status).presence_in(Forum::Thread::Filter::STATUSES)
  def filter = string_param(:filter).presence_in(Forum::Thread::Filter::PERSONAL_FILTERS)
  def personal_list? = filter.present? || mine.any?

  # The slug is only there for people. Old and mistyped ones go to the real one.
  def redirect_to_canonical_slug!
    return if params[:slug] == @thread.slug

    path = [forum_thread_path(@thread.slug, @thread), params[:post_number]].compact.join("/")
    path = "#{path}?#{request.query_string}" if request.query_string.present?
    redirect_to path, status: :moved_permanently
  end
end
