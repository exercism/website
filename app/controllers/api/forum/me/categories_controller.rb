# The categories the signed-in user can see, including staff-only ones for
# staff. The public categories endpoint lists only the public ones.
class API::Forum::Me::CategoriesController < API::Forum::BaseController
  skip_before_action :ensure_onboarded!

  def index
    categories = ::Forum.staff?(current_user) ? ::Forum::Category.all : ::Forum::Category.public_only
    render json: { categories: ::Forum::SerializeCategories.(categories) }
  end
end
