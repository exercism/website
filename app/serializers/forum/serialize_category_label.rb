# What it takes to label a thread with its category. A subcategory comes with
# its parent, so a thread can be labelled "Building Exercism > Moderators".
class Forum::SerializeCategoryLabel
  include Mandate

  initialize_with :category

  def call
    label(category).merge(parent: category.parent && label(category.parent))
  end

  private
  def label(category) = { id: category.key, slug: category.slug, path: category.path_slug, name: category.name }
end
