# The category tree: top-level categories in order, each with its subcategories.
class Forum::SerializeCategories
  include Mandate

  initialize_with :categories

  def call
    all = categories.includes(:parent).ordered.to_a
    children = all.select(&:parent_id).group_by(&:parent_id)

    all.reject(&:parent_id).map do |category|
      Forum::SerializeCategory.(category, subcategories: children.fetch(category.id, []))
    end
  end
end
