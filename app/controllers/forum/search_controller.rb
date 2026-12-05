# A search's URL holds whatever the visitor typed, so these pages aren't
# cached. Otherwise anyone could fill the cache. Moderators also get results
# from staff-only categories, so the results depend on the viewer.
class Forum::SearchController < Forum::BaseController
  before_action :use_category!
  inertia_ssr!

  def index
    render_inertia "Forum/Search/Index", props: {
      meta: forum_meta("Search the forum", canonical_path: nil),
      results: -> { results },
      categories: -> { Forum::SerializeCategories.(Forum::Category.visible_to(current_user)) },
      tracks: -> { serialize_tracks },
      query: {
        q: query, category: params[:category].presence, track: params[:track].presence, resolved: resolved?,
        after: after&.iso8601, before: before&.iso8601
      }
    }
  end

  private
  # Only moderators can search a staff-only category.
  def use_category!
    return if params[:category].blank?

    @category = Forum::Category.from_path(params[:category])
    render_404 unless @category&.visible_to?(current_user)
  end

  def results
    return nil if query.blank?

    matches = Forum::Thread::RetrieveSearchMatches.(threads.map(&:id), query, after:, before:)
    SerializePaginatedCollection.(threads, data: Forum::SerializeSearchResults.(threads, matches))
  end

  memoize
  def threads
    track = Track.find_by(slug: params[:track]) if params[:track].present?
    # The track slug is in the URL, so one that doesn't exist matches nothing.
    return Forum::Thread.none.page(1) if params[:track].present? && track.nil?

    Forum::Thread::Search.(
      query, category: @category, track:, resolved: resolved? || nil, user: current_user, after:, before:, page: params[:page]
    )
  end

  def query = params[:q].to_s.strip

  # Dates that aren't YYYY-MM-DD are ignored.
  memoize
  def after = Forum::Thread::ParseSearchDate.(params[:after])

  memoize
  def before = Forum::Thread::ParseSearchDate.(params[:before])
  def resolved? = !!ActiveModel::Type::Boolean.new.cast(params[:resolved])
end
