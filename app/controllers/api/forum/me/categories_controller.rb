# The categories the signed-in user can see, including staff-only ones for
# staff. The public categories endpoint lists only the public ones.
class API::Forum::Me::CategoriesController < API::Forum::BaseController
  # The forum's front-end makes several of these reads on every page, so they
  # share one allowance in place of the site-wide one.
  skip_before_action :rate_limit_for_user!
  rate_limit_for_user :forum_reads, max: 300, within: 1.minute
  skip_before_action :ensure_onboarded!

  def index
    categories = ::Forum.staff?(current_user) ? ::Forum::Category.all : ::Forum::Category.public_only
    render json: { categories: ::Forum::SerializeCategories.(categories) }
  end
end
