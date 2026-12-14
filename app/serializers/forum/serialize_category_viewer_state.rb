# Whether the user watches the list being shown, which is a category or the
# part of it that the filter narrows it to. A watch on a wider list covers this
# one too, so watching_within names the widest one the user watches.
class Forum::SerializeCategoryViewerState
  include Mandate

  initialize_with :category, :user, filter: {}

  def call
    return nil if user.nil? || category.nil?

    { is_watching: own_watches.any?, watching_within: wider_watches.min_by(&:specificity)&.list_name }
  end

  private
  def own_watches = partitioned_watches.first
  def wider_watches = partitioned_watches.second

  memoize
  def partitioned_watches
    Forum::CategoryWatch.where(user:).covering(category, **filter).
      partition { |watch| watch.category == category && watch.filter == filter }
  end
end
