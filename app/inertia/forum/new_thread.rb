# The new-thread URL (pages/Forum/Threads/New.tsx). The page shows the thread
# list with the new-thread composer open over it. The track and exercise slugs
# prefill the composer, so that a track's or an exercise's page can link to a
# new thread about it, and the locale prefills a Translation thread's
# language.
class Inertia::Forum::NewThread < Inertia::Forum::Page
  component "Forum/Threads/New"
  access :private

  def initialize(user, category_id:, track_slug:, exercise_slug:, locale: nil)
    super(user)

    @locale = locale
    @category_id = category_id
    @track_slug = track_slug
    @exercise_slug = exercise_slug
  end

  def props
    {
      **super,
      **new_thread_props,
      initial_category_id: category_id,
      initial_track_slug: track_slug,
      initial_exercise_slug: exercise_slug,
      initial_locale: locale
    }
  end

  private
  attr_reader :category_id, :track_slug, :exercise_slug, :locale

  def heading = t("forum.threads.new.heading")
end
