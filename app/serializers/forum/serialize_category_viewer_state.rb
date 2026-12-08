# Whether the user watches the category being listed. Watching a top-level
# category covers its areas, so an area's list also says whether the user
# watches its parent.
class Forum::SerializeCategoryViewerState
  include Mandate

  initialize_with :category, :user

  def call
    return nil if user.nil? || category.nil?

    {
      is_watching: Forum::CategoryWatch.exists?(user:, category:),
      is_watching_parent: category.parent_id.present? && Forum::CategoryWatch.exists?(user:, category_id: category.parent_id)
    }
  end
end
