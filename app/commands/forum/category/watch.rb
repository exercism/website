# Starts the user watching the category.
class Forum::Category::Watch
  include Mandate

  initialize_with :category, :user

  def call = Forum::CategoryWatch.create_or_find_by!(user:, category:)
end
