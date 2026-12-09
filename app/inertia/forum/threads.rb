# The one list of threads, at /forum and /forum/<category>/...
# (pages/Forum/Threads/Index.tsx). The category, track, exercise, "mine",
# status and sort choices all come from the URL. Each choice is a partial reload, so the
# props that hit the database are computed props.
class Inertia::Forum::Threads < Inertia::Forum::Page
  DESCRIPTION = "Ask questions, share what you're learning and talk with the Exercism community.".freeze
  ALL_THREADS = "All threads".freeze

  component "Forum/Threads/Index"
  access :public

  # track is a Track, Forum::Thread::Filter::GENERAL for threads about no
  # track, or nil. exercise is one of the track's exercises, or nil.
  def initialize(user, category:, track:, order:, page:, mine:, status:, filter:, exercise: nil)
    super(user)

    @category = category
    @track = track
    @exercise = exercise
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
      tab_counts: computed { ::Forum::Thread::CountUnseen.(user, category:, track:, exercise:, mine:, status:) },
      category: computed { category && ::Forum::SerializeCategory.(category) },
      category_viewer_state: computed { ::Forum::SerializeCategoryViewerState.(category, user) },
      categories: computed { visible_categories },
      track: track.is_a?(Track) ? track.slug : track&.to_s,
      # The track picker fetches the list itself, so the page sends only the
      # chosen track, for the heading and the picker's first render.
      selected_track: track.is_a?(Track) ? ::Forum::SerializeTrack.(track) : nil,
      exercise: exercise && { slug: exercise.slug, title: exercise.title },
      mine:,
      status:,
      order:,
      filter:
    }
  end

  # A track's list says which track, and an exercise's which exercise, so that
  # each list has its own description in search results.
  def description
    return DESCRIPTION unless category
    return category.description unless track

    "#{about} in #{category_names.join(' - ')}, on Exercism's community forum. #{category.description}"
  end

  private
  attr_reader :category, :track, :exercise, :order, :page, :mine, :status, :filter

  # The heading's category, area, track and exercise
  def heading
    parts = category_names
    parts = [ALL_THREADS] if parts.empty?
    parts << (track.is_a?(Track) ? track.title : "General") if track
    parts << exercise.title if exercise
    parts.join(" - ")
  end

  def category_names = [category&.parent&.name, category&.name].compact

  def about
    return "Threads about the #{exercise.title} exercise on the #{track.title} track" if exercise
    return "Threads about #{track.title}" if track.is_a?(Track)

    "Threads about no particular track"
  end

  memoize
  def threads
    ::Forum::Thread::Retrieve.(
      category:, track:, exercise:, order:, page:, user:, mine:, status:, filter:
    )
  end

  # The user's unread and new markers for the page's threads
  def thread_states
    return {} unless user

    ::Forum::Thread::RetrieveStatesForUser.(user, threads.map(&:id))
  end

  # The categories' counts are a list, because the props' keys are
  # camelized, which would turn a key such as off_topic into offTopic.
  # A signed-out visitor has none.
  def category_counts
    counts = ::Forum::Thread::CountUnseenByCategory.(::Forum::Category.visible_to(user).reject(&:parent), user)
    return nil if counts.nil?

    { all: counts[:all], categories: counts[:categories].map { |id, count| { id:, count: } } }
  end
end
