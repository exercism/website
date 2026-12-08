class Forum::ThreadsController < Forum::BaseController
  DESCRIPTION = "Ask questions, share what you're learning and talk with the Exercism community.".freeze
  ALL_THREADS = "All threads".freeze

  # The personal lists (unread, new and "mine") are for signed-in users.
  before_action :authenticate_user!, if: -> { action_name == "new" || (action_name == "index" && personal_list?) }
  before_action :ensure_onboarded!, only: :new

  before_action :use_category!, only: :index
  before_action :use_track!, only: :index
  before_action -> { use_thread!(params[:id]) }, only: :show
  before_action :redirect_to_canonical_slug!, only: :show
  before_action :cache_public_page!, only: %i[index show]
  inertia_ssr! only: %i[index show]

  # The one list of threads, at /forum and /forum/c/<category>. The category,
  # track, "mine", status and sort choices are all in the URL.
  def index
    render_inertia "Forum/Threads/Index", props: {
      meta: forum_meta(list_title, description: @category&.description || DESCRIPTION),
      threads: -> { SerializePaginatedCollection.(threads, serializer: Forum::SerializeThreads) },
      thread_states: -> { thread_states },
      counts: -> { category_counts },
      category: -> { @category && Forum::SerializeCategory.(@category) },
      category_viewer_state: -> { Forum::SerializeCategoryViewerState.(@category, current_user) },
      categories: -> { visible_categories },
      tracks: -> { serialize_tracks },
      track: track_param,
      mine:,
      status:,
      order: thread_order,
      filter:
    }
  end

  def show
    render_inertia "Forum/Threads/Show", props: {
      meta: forum_meta(@thread.title, canonical_path: forum_thread_path(@thread.slug, @thread)),
      thread: -> { Forum::SerializeThread.(@thread) },
      posts: -> { serialize_posts },
      viewer_state: -> { Forum::SerializeThreadViewerState.(@thread, posts, current_user) },
      participants: -> { Forum::SerializeThreadParticipants.(@thread) },
      moderation: -> { moderation_props },
      post_number: params[:post_number]&.to_i,
      reply_draft: InertiaRails.optional { reply_draft }
    }
  end

  # The track and exercise slugs prefill the composer, so that a track's or an
  # exercise's page can link to a new thread about it.
  def new
    render_inertia "Forum/Threads/New", props: {
      meta: forum_meta("New thread"),
      **new_thread_props,
      initial_category_id: params[:category].presence&.to_i,
      initial_track_slug: params[:track].presence,
      initial_exercise_slug: params[:exercise].presence
    }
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

  def category_counts
    Forum::Thread::CountByCategory.(
      Forum::Category.visible_to(current_user).top_level.ordered.includes(:parent), user: current_user, mine:, status:
    )
  end

  def track_param = @track.is_a?(Track) ? @track.slug : @track&.to_s

  # The heading's category, area and track, as a title for the head tags.
  def list_title
    parts = [@category&.parent&.name, @category&.name].compact
    parts = [ALL_THREADS] if parts.empty?
    parts << (@track.is_a?(Track) ? @track.title : "General") if @track
    parts.join(" - ")
  end

  memoize
  def threads
    Forum::Thread::Retrieve.(
      category: @category, track: @track, order: thread_order, page: params[:page], user: current_user, mine:, status:,
      filter:, include_restricted: @category&.restricted? || personal_list?
    )
  end

  memoize
  def mine = params[:mine].to_s.split(",").uniq & Forum::Thread::Filter::MINE

  def status = params[:status].presence_in(Forum::Thread::Filter::STATUSES)
  def filter = params[:filter].presence_in(Forum::Thread::Filter::PERSONAL_FILTERS)
  def personal_list? = filter.present? || mine.any?

  # What a moderator needs to change where a thread belongs. Everyone else
  # gets nil.
  def moderation_props
    return nil unless Forum.moderator?(current_user)

    { categories: visible_categories, tracks: serialize_tracks }
  end

  # The slug is only there for people. Old and mistyped ones go to the real one.
  def redirect_to_canonical_slug!
    return if params[:slug] == @thread.slug

    redirect_to [forum_thread_path(@thread.slug, @thread), params[:post_number]].compact.join("/"), status: :moved_permanently
  end

  def serialize_posts
    SerializePaginatedCollection.(posts, serializer: Forum::SerializePosts, serializer_args: [current_user],
      meta: { per_page: Forum::Post::PER_PAGE })
  end

  memoize
  def posts = Forum::Post::RetrieveForThread.(@thread, page: params[:page], post_number: params[:post_number])
end
