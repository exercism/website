# Stops the user watching the category, or the part of it that the filter
# narrows it to. Their other watches in the category stay. Categories have no
# automatic watching, so nothing needs remembering and the row goes.
class Forum::Category::Unwatch
  include Mandate

  initialize_with :category, :user, filter: {}

  def call = Forum::CategoryWatch.where(user:).on_list(category, filter).delete_all
end
