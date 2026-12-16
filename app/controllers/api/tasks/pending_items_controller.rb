class API::Tasks::PendingItemsController < API::Tasks::BaseController
  def index
    items = ::Task::RetrievePendingItems.(
      page: number_param(:page) || 1,
      per_page: number_param(:per_page, max: ::Task::RetrievePendingItems::MAX_PER_PAGE) ||
        ::Task::RetrievePendingItems::DEFAULT_PER_PAGE
    )

    render json: {
      items: items.map { |item| ::Task::SerializeItem.(item) },
      meta: { current_page: items.current_page, total_count: items.total_count, total_pages: items.total_pages }
    }
  end
end
