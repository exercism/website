# A thread as it appears in a list. A list passes the participants' users, keyed
# by id, so that it loads them in one query (see Forum::SerializeThreads).
class Forum::SerializeThreadSummary
  include Mandate

  initialize_with :thread, users: nil

  def call
    {
      id: thread.id,
      slug: thread.slug,
      title: thread.title,
      category: Forum::SerializeCategoryLabel.(thread.category).merge(is_track_specific: thread.category.track_specific?),
      track: thread.track && Forum::SerializeTrack.(thread.track),
      exercise: thread.exercise && serialize_exercise,
      author: thread.first_post_pending_moderation? ? nil : Forum::SerializeAuthor.(thread.user),
      last_poster: Forum::SerializeAuthor.(thread.last_post_user),
      participants:,
      posts_count: thread.posts_count,
      likes_count: thread.likes_count,
      views_count: thread.views_count,
      is_resolved: thread.resolved?,
      is_pinned: thread.pinned?,
      is_locked: thread.locked?,
      created_at: thread.created_at.iso8601,
      last_posted_at: thread.last_posted_at.iso8601,
      links: {
        self: Exercism::Routes.forum_thread_path(thread.slug, thread)
      }
    }
  end

  private
  # A participant whose account was deleted since is left out.
  def participants
    found = users || User.includes(:profile).where(id: thread.participant_ids).index_by(&:id)
    thread.participant_ids.filter_map { |id| found[id] }.map { |user| Forum::SerializeAuthor.(user) }
  end

  def serialize_exercise
    exercise = thread.exercise
    {
      slug: exercise.slug,
      title: exercise.title,
      icon_url: exercise.icon_url,
      # A thread's exercise is always in its track, which lists have loaded.
      url: Exercism::Routes.track_exercise_path(thread.track, exercise)
    }
  end
end
