# The page that a forum email's Unwatch link opens
# (pages/Forum/Threads/Unwatches/Show.tsx). The token comes from the link (see
# Forum::UnwatchToken). If it is bad, or names another thread, unwatch is nil
# and the page says the link isn't valid. The page's buttons send the token to
# the API, which checks it again. The text comes from Rails, with the
# category's name filled in, so the page renders on the server.
class Inertia::Forum::Unwatch < Inertia::Forum::Page
  component "Forum/Threads/Unwatches/Show"
  access :private
  canonical_url { nil }

  SCOPE = "forum.threads.unwatches.show".freeze
  private_constant :SCOPE

  def initialize(user, token, thread_id:)
    super(user)

    @token = token
    @thread_id = thread_id
  end

  def props
    {
      **super,
      unwatch: computed { unwatch },
      copy: computed { copy },
      preferences_url: computed { preferences_url }
    }
  end

  private
  attr_reader :token, :thread_id

  def heading = t("#{SCOPE}.heading")

  def copy
    category_name = unwatch_token&.category&.name
    translations(SCOPE).merge(
      watching_through_category: t("#{SCOPE}.watching_through_category", category_name:),
      watching_category: t("#{SCOPE}.watching_category", category_name:),
      stop_watching_category: t("#{SCOPE}.stop_watching_category", category_name:)
    )
  end

  def unwatch
    return nil unless unwatch_token

    thread = unwatch_token.thread
    category = unwatch_token.category
    {
      token:,
      thread: { id: thread.id, slug: thread.slug, title: thread.title },
      category: category && { id: category.key, name: category.name },
      is_emailed_about_thread: unwatch_token.emailed_about_thread?,
      is_watching_thread: unwatch_token.watching_thread?,
      is_watching_category: unwatch_token.watching_category?
    }
  end

  # The unsubscribe page works without signing in, as this page does.
  def preferences_url
    preferences_token = unwatch_token&.user&.communication_preferences&.token
    return helpers.communication_preferences_settings_url unless preferences_token

    helpers.unsubscribe_url(token: preferences_token, key: :email_on_forum_post_notification)
  end

  memoize
  def unwatch_token
    read = ::Forum::UnwatchToken.read(token)
    read if read&.thread&.id == thread_id.to_i
  end
end
