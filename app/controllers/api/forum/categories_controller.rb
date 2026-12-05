# The categories the user can see, as a tree of top-level categories with their
# subcategories.
class API::Forum::CategoriesController < API::Forum::BaseController
  skip_before_action :ensure_onboarded!

  def index
    render json: { categories: ::Forum::SerializeCategories.(::Forum::Category.visible_to(current_user)) }
  end
end
