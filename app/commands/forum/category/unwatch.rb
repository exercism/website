class Forum::Category::Unwatch
  include Mandate

  initialize_with :category, :user, filter: {}

  def call = Forum::CategoryWatch.where(user:).on_list(category, filter).delete_all
end
