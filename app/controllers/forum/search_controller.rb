# A search's URL holds whatever the visitor typed, so these pages aren't
# cached. Otherwise anyone could fill the cache. Moderators also get results
# from staff-only categories, so the results depend on the viewer.
#
# The URL has one `q`, which holds the words and the filters (see
# Forum::Thread::ParseSearchQuery).
class Forum::SearchController < Forum::BaseController
  inertia_ssr!

  def index
    render_inertia "Forum/Search/Index", props: {
      meta: forum_meta("Search the forum", canonical_path: nil),
      results: -> { results },
      categories: -> { Forum::SerializeCategories.(Forum::Category.visible_to(current_user)) },
      tracks: -> { serialize_tracks },
      query: { q: query }
    }
  end

  private
  def results
    return nil if query.blank?

    matches = Forum::Thread::RetrieveSearchMatches.(threads.map(&:id), query, user: current_user)
    SerializePaginatedCollection.(threads, data: Forum::SerializeSearchResults.(threads, matches))
  end

  memoize
  def threads = Forum::Thread::Search.(query, user: current_user, page: params[:page])

  def query = params[:q].to_s.strip
end
