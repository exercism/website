class API::Forum::CategoriesController < API::Forum::PublicBaseController
  def index
    cache_publicly!(TTL)
    render json: { categories: ::Forum::SerializeCategories.(::Forum::Category.public_only) }
  end

  TTL = 5.minutes
  private_constant :TTL
end
