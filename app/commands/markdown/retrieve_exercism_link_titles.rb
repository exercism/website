# Gives the titles of the Exercism pages among some URLs, from our own data,
# as { url => title }: a track, an exercise, a published solution, a profile, a
# docs page, or a forum thread (on our forum, or its old address on Discourse,
# where each imported thread had the same id). Any other URL is left out.
#
# Posts and messages read the same in every locale, so the titles are in the
# default locale, worded as the pages' own <title>s.
#
# Only pages that everyone can see get a title, so a link can't reveal the
# title of a thread in the moderators' categories, say.
class Markdown::RetrieveExercismLinkTitles
  include Mandate

  initialize_with :urls

  # Each URL is a few queries, and a post rarely links to more pages than this.
  MAX_URLS = 20

  def call
    urls.uniq.lazy.filter_map { |url| [url, URI.parse(url)] if LinkTitle.exercism_url?(url) }.first(MAX_URLS).
      to_h { |url, uri| [url, title_for(uri)] }.compact
  end

  private
  def title_for(uri)
    I18n.with_locale(I18n.default_locale) do
      next discourse_thread_title(uri.path) if uri.host.casecmp?(LinkTitle::DISCOURSE_HOST)

      params = Rails.application.routes.recognize_path(uri.path.presence || "/")
      page_title(params)
    end
  rescue ActionController::RoutingError, ActiveRecord::RecordNotFound
    nil
  end

  def page_title(params)
    case params.values_at(:controller, :action)
    in ["tracks", "show"] then track_title(params[:id])
    in ["tracks/exercises", "show"] then exercise_title(params[:track_id], params[:id])
    in ["tracks/community_solutions", "show"] then solution_title(params[:track_id], params[:exercise_id], params[:id])
    in ["profiles", "show"] then profile_title(params[:id])
    in ["docs", "show"] then doc_title(params[:section], params[:slug])
    in ["forum/threads", "show"] then thread_title(params[:id])
    else nil
    end
  end

  def track_title(slug)
    track = track_for(slug)
    track && I18n.t("helpers.meta_tags.track.title", track_title: track.title)
  end

  def exercise_title(track_slug, exercise_slug)
    track = track_for(track_slug)
    exercise = track && exercise_for(track, exercise_slug)
    exercise && I18n.t("helpers.meta_tags.exercise.title", exercise_title: exercise.title, track_title: track.title)
  end

  def solution_title(track_slug, exercise_slug, handle)
    track = track_for(track_slug)
    exercise = track && exercise_for(track, exercise_slug)
    user = exercise && User.find_by(handle:)
    return unless user&.solutions&.published&.exists?(exercise_id: exercise.id)

    I18n.t("tracks.community_solutions.show.meta_title", author_handle: user.handle, exercise_title: exercise.title,
      track_title: track.title)
  end

  def profile_title(handle)
    user = User.find_by(handle:)
    user&.profile && I18n.t("profiles.show.meta_title", user_handle: user.handle)
  end

  def doc_title(section, slug)
    doc = Document.find_by(section:, slug:)
    doc && I18n.t("docs.show.meta_title", doc_title: doc.title)
  end

  def thread_title(id) = Forum::Thread.visible_to(nil).find_by(id:)&.title_text

  def discourse_thread_title(path)
    id = path.to_s.match(DISCOURSE_THREAD)&.[](:id)
    id && thread_title(id)
  end

  def track_for(slug) = Track.active.find_by(slug:)
  def exercise_for(track, slug) = track.exercises.where.not(status: :wip).find_by(slug:)

  DISCOURSE_THREAD = %r{\A/t/[^/]+/(?<id>\d+)(?:/\d+)?/?\z}
  private_constant :DISCOURSE_THREAD
end
