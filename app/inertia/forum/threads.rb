# The one list of threads, at /forum and /forum/c/<category>
# (pages/Forum/Threads/Index.tsx). The category, track, "mine", status and
# sort choices all come from the URL. Each choice is a partial reload, so the
# props that hit the database are computed props.
class Inertia::Forum::Threads < Inertia::Forum::Page
  DESCRIPTION = "Ask questions, share what you're learning and talk with the Exercism community.".freeze
  ALL_THREADS = "All threads".freeze

  component "Forum/Threads/Index"
  access :public

  # track is a Track, Forum::Thread::Filter::GENERAL for threads about no
  # track, or nil.
  def initialize(user, category:, track:, order:, page:, mine:, status:, filter:)
    super(user)

    @category = category
    @track = track
    @order = order
    @page = page
    @mine = mine
    @status = status
    @filter = filter
  end

  def props
    {
      **super,
      threads: computed { SerializePaginatedCollection.(threads, serializer: ::Forum::SerializeThreads) },
      thread_states: computed { thread_states },
      counts: computed { category_counts },
      category: computed { category && ::Forum::SerializeCategory.(category) },
      category_viewer_state: computed { ::Forum::SerializeCategoryViewerState.(category, user) },
      categories: computed { visible_categories },
      tracks: computed { serialize_tracks },
      track: track.is_a?(Track) ? track.slug : track&.to_s,
      mine:,
      status:,
      order:,
      filter:
    }
  end

  def description = category&.description || DESCRIPTION

  private
  attr_reader :category, :track, :order, :page, :mine, :status, :filter

  # The heading's category, area and track
  def heading
    parts = [category&.parent&.name, category&.name].compact
    parts = [ALL_THREADS] if parts.empty?
    parts << (track.is_a?(Track) ? track.title : "General") if track
    parts.join(" - ")
  end

  memoize
  def threads
    ::Forum::Thread::Retrieve.(
      category:, track:, order:, page:, user:, mine:, status:, filter:,
      include_restricted: category&.restricted? || filter.present? || mine.any?
    )
  end

  # The user's unread and new markers for the page's threads
  def thread_states
    return {} unless user

    ::Forum::Thread::RetrieveStatesForUser.(user, threads.map(&:id))
  end

  def category_counts
    ::Forum::Thread::CountByCategory.(
      ::Forum::Category.visible_to(user).top_level.ordered.includes(:parent), user:, mine:, status:
    )
  end
end
