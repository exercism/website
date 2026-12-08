class Forum::ThreadsController < Forum::BaseController
  # The personal lists (unread, new and "mine") are for signed-in users.
  before_action :authenticate_user!, if: -> { action_name == "new" || (action_name == "index" && personal_list?) }
  before_action :ensure_onboarded!, only: :new

  before_action :use_category!, only: :index
  before_action :use_track!, only: :index
  before_action -> { use_thread!(params[:id]) }, only: :show
  before_action :redirect_to_canonical_slug!, only: :show
  before_action :cache_public_page!, only: %i[index show]

  # The one list of threads, at /forum and /forum/c/<category>. The category,
  # track, "mine", status and sort choices are all in the URL.
  def index
    render inertia_page: Inertia::Forum::Threads.new(
      current_user,
      category: @category, track: @track, order: params[:order] == "top" ? :top : :latest, page: params[:page],
      mine:, status:, filter:
    )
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
      category_id: params[:category].presence&.to_i,
      track_slug: params[:track].presence,
      exercise_slug: params[:exercise].presence
    )
  end

  private
  def use_category!
    return if params[:slug].blank?

    @category = Forum::Category.from_path([params[:slug], params[:subslug]].compact.join("/"))
    render_404 unless @category&.visible_to?(current_user)
  end

  # ?track= is a track's slug, or "general" for threads about no track. It
  # only applies to the categories that are about tracks.
  def use_track!
    return unless @category&.track_specific? && params[:track].present?
    return @track = Forum::Thread::Filter::GENERAL if params[:track] == "general"

    @track = Track.find_by(slug: params[:track])
    render_404 unless @track
  end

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
