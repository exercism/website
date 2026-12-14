# Search results (pages/Forum/Search/Index.tsx). The query holds the words and
# the filters (see Forum::Thread::ParseSearchQuery). A search's URL holds
# whatever the visitor typed, so every search names the search page without
# its query as canonical, as Inertia::Forum::Page does for every page.
class Inertia::Forum::Search < Inertia::Forum::Page
  component "Forum/Search/Index"
  access :public

  PER_PAGE = 15
  private_constant :PER_PAGE

  def initialize(user, query:, page:)
    super(user)

    @query = query
    @page = page
  end

  def props
    {
      **super,
      results: computed { results },
      categories: computed { visible_categories },
      query: { q: query }
    }
  end

  private
  attr_reader :query, :page

  def heading = t("forum.search.index.heading")

  def results
    return nil if query.blank?

    matches = ::Forum::Thread::RetrieveSearchMatches.(threads.map(&:id), query, user:)
    SerializePaginatedCollection.(threads, data: ::Forum::SerializeSearchResults.(threads, matches, user:))
  end

  memoize
  def threads = ::Forum::Thread::Search.(query, user:, page:, per: PER_PAGE)
end
