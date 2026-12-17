# The one list of threads, at /forum and /forum/<category>/...
# (pages/Forum/Threads/Index.tsx). The category, track, exercise, "mine",
# status and sort choices all come from the URL. Each choice is a partial reload, so the
# props that hit the database are computed props.
#
# The threads and the counts stay up to date while the page is open. They listen
# to each category the list covers (see Forum::Thread::NotifyReaders).
class Inertia::Forum::Threads < Inertia::Forum::Page
  component "Forum/Threads/Index"
  access :public

  # track is a Track, Forum::Thread::Filter::GENERAL for threads about no
  # track, or nil. exercise is one of the track's exercises, or nil. locale is
  # one of Forum::THREAD_LOCALES, or nil.
  def initialize(user, category:, track:, order:, page:, mine:, status:, filter:, exercise: nil, locale: nil)
    super(user)

    @locale = locale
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
      threads: live(*streams) { SerializePaginatedCollection.(threads, serializer: ::Forum::SerializeThreads) },
      threadStates: live(*streams) { thread_states },
      counts: live(*streams) { category_counts },
      tabCounts: live(*streams) { tab_counts },
      category: computed { category && ::Forum::SerializeCategory.(category) },
      category_viewer_state: computed { category_viewer_state },
      categories: computed { visible_categories },
      track: track.is_a?(Track) ? track.slug : track&.to_s,
      # The track picker fetches the list itself, so the page sends only the
      # chosen track, for the heading and the picker's first render.
      selected_track: track.is_a?(Track) ? ::Forum::SerializeTrack.(track) : nil,
      exercise: exercise && { slug: exercise.slug, title: exercise.title },
      locale:,
      mine:,
      status:,
      order:,
      filter:
    }
  end

  # A track's list says which track, and an exercise's which exercise, so that
  # each list has its own description in search results.
  def description
    return super unless category
    return t("forum.threads.index.locale_description", language: language_name, category_description: category.description) if locale
    return category.description unless track

    t("forum.threads.index.track_description",
      about:, categories: category_names.join(" - "), category_description: category.description)
  end

  private
  attr_reader :category, :track, :exercise, :locale, :order, :page, :mine, :status, :filter

  # The heading's category, area, track and exercise, or language
  def heading
    parts = category_names
    parts = [t("forum.threads.index.all_threads")] if parts.empty?
    parts << (track.is_a?(Track) ? track.title : t("forum.general_track")) if track
    parts << exercise.title if exercise
    parts << language_name if locale
    parts.join(" - ")
  end

  def language_name = ::Forum.locale_name(locale)

  def category_names = [category&.parent&.name, category&.name].compact

  def about
    return t("forum.threads.index.about_exercise", exercise: exercise.title, track: track.title) if exercise
    return t("forum.threads.index.about_track", track: track.title) if track.is_a?(Track)

    t("forum.threads.index.about_no_track")
  end

  memoize
  def threads
    ::Forum::Thread::Retrieve.(
      category:, track:, exercise:, locale:, order:, page:, user:, mine:, status:, filter:
    )
  end

  def category_viewer_state
    ::Forum::SerializeCategoryViewerState.(
      category, user, filter: ::Forum::CategoryWatch.filter_for(track:, exercise:, locale:)
    )
  end

  # A parent category's list includes its areas' threads. The viewer only hears
  # about the categories they can see.
  memoize
  def streams
    visible = ::Forum::Category.visible_to(user)
    visible &= [category, *category.subcategories] if category
    visible.map(&:live_stream)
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
    counts = ::Forum::Thread::CountUnseenByCategory.(
      ::Forum::Category.visible_to(user).reject(&:parent), user, per_category: unseen_per_category
    )
    return nil if counts.nil?

    { all: counts[:all], categories: counts[:categories].map { |id, count| { id:, count: } } }
  end

  def tab_counts
    ::Forum::Thread::CountUnseen.(user, category:, track:, exercise:, locale:, mine:, status:, per_category: unseen_per_category)
  end

  # The cards and the tabs both count the user's unread and new threads, so
  # they share one count of each category's.
  memoize
  def unseen_per_category = ::Forum::Thread::CountUnseenPerCategory.(user)
end
