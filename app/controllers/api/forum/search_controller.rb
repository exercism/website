class API::Forum::SearchController < API::Forum::PublicBaseController
  before_action :use_category!
  before_action :use_tag!

  def index
    if params[:q].blank?
      disable_caching!
      return render_400(:forum_search_query_missing)
    end
    return render_category_not_found! if staff_only_content?

    threads = ::Forum::Thread::Search.(
      params[:q], category: @category, tag: @tag, solved:, page: params[:page]
    )
    matches = ::Forum::Thread::RetrieveSearchMatches.(threads.map(&:id), params[:q])

    cache_publicly!(TTL)
    render json: SerializePaginatedCollection.(threads, data: ::Forum::SerializeSearchResults.(threads, matches))
  end

  private
  def solved
    return nil if params[:solved].blank?

    ActiveModel::Type::Boolean.new.cast(params[:solved])
  end

  TTL = 5.minutes
  private_constant :TTL
end
