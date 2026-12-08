# The category tree: the top-level categories given, in order, each with
# those of its subcategories that are given too.
class Forum::SerializeCategories
  include Mandate

  initialize_with :categories

  def call
    categories.reject(&:parent).map do |category|
      Forum::SerializeCategory.(category, subcategories: category.subcategories & categories)
    end
  end
end
