# A thread as it appears in a list. A list passes its people already
# serialized, keyed by user id, so that it loads and serializes each person
# once, however many of its threads they are in (see Forum::SerializeThreads).
class Forum::SerializeThreadSummary
  include Mandate

  initialize_with :thread, authors: nil

  def call
    {
      id: thread.id,
      slug: thread.slug,
      title: thread.title,
      title_html: thread.title_html,
      category: Forum::SerializeCategoryLabel.(thread.category).merge(
        is_track_specific: thread.category.track_specific?, is_locale_specific: thread.category.locale_specific?
      ),
      track: thread.track && Forum::SerializeTrack.(thread.track),
      locale: thread.locale,
      locale_name: thread.locale && Forum.locale_name(thread.locale),
      exercise: thread.exercise && serialize_exercise,
      author: thread.first_post_pending_moderation? ? nil : author(thread.user),
      last_poster: author(thread.last_post_user),
      is_last_post_reply: thread.last_post_reply?,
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
  def author(user) = user && (authors&.fetch(user.id, nil) || Forum::SerializeAuthor.(user))

  # A participant whose account was deleted since is left out.
  def participants
    found = authors || User.includes(:profile).where(id: thread.participant_ids).to_h { |user| [user.id, author(user)] }
    thread.participant_ids.filter_map { |id| found[id] }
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
