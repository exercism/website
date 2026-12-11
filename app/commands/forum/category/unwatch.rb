# Stops the user watching the category. Categories have no automatic watching,
# so nothing needs remembering and the row goes.
class Forum::Category::Unwatch
  include Mandate

  initialize_with :category, :user

  def call = Forum::CategoryWatch.where(user:, category:).delete_all
end
