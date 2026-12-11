# How many threads are in the user's Unread and New lists, with the list's other
# filters applied, for the counts in its tabs.
#
# A list that is filtered by no more than its category can add up the counts
# from CountUnseenPerCategory, which the page has already made for the
# categories' cards. The page passes them as per_category.
class Forum::Thread::CountUnseen
  include Mandate

  initialize_with :user, category: nil, track: nil, exercise: nil, locale: nil, mine: [], status: nil, per_category: nil

  # { "unread" => 4, "new" => 3 }, or nil with no user.
  def call
    return nil if user.nil?
    return add_up_categories if per_category && only_by_category?

    Forum::Thread::Filter::PERSONAL_FILTERS.index_with do |filter|
      Forum::Thread::Filter.(category:, track:, exercise:, locale:, user:, mine:, status:, filter:).count
    end
  end

  private
  def only_by_category? = track.nil? && exercise.nil? && locale.nil? && Array(mine).empty? && status.blank?

  def add_up_categories
    keys = category && [category, *category.subcategories].map(&:key)
    per_category.transform_values { |counts| (keys ? counts.values_at(*keys) : counts.values).compact.sum }
  end
end
