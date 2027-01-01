class Forum::Category::Watch
  include Mandate

  initialize_with :category, :user, filter: {}

  def call
    Forum::CategoryWatch.create_or_find_by!(user:, category:, **Forum::CategoryWatch::NO_FILTER, **filter)
  end
end
