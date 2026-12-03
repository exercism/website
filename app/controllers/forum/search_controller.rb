# A search's URL holds whatever the visitor typed, so these pages aren't
# cached. Otherwise anyone could fill the cache.
class Forum::SearchController < Forum::BaseController
  before_action :use_category!
  inertia_ssr!

  def index
    render_inertia "Forum/Search/Index", props: {
      meta: forum_meta("Search the forum", canonical_path: nil),
      results: -> { results },
      categories: -> { Forum::SerializeCategories.(Forum::Category.public_only) },
      query: { q: query, category: params[:category].presence, tag: params[:tag].presence, resolved: resolved? }
    }
  end

  private
  # Staff-only categories are never searched.
  def use_category!
    return if params[:category].blank?

    @category = Forum::Category.from_path(params[:category])
    render_404 unless @category&.public?
  end

  def results
    return nil if query.blank?

    matches = Forum::Thread::RetrieveSearchMatches.(threads.map(&:id), query)
    SerializePaginatedCollection.(threads, data: Forum::SerializeSearchResults.(threads, matches))
  end

  memoize
  def threads
    tag = Forum::Tag.find_by(name: params[:tag]) if params[:tag].present?
    # The tag is typed in, so one that doesn't exist matches nothing.
    return Forum::Thread.none.page(1) if params[:tag].present? && tag.nil?

    Forum::Thread::Search.(query, category: @category, tag:, resolved: resolved? || nil, page: params[:page])
  end

  def query = params[:q].to_s.strip
  def resolved? = !!ActiveModel::Type::Boolean.new.cast(params[:resolved])
end
