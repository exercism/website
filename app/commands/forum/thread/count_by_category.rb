# How many threads match the mine and status filters in each top-level
# category, and in all the categories the user can see. A category counts its
# subcategories' threads, as its list does. The counts leave out the track
# filter, because choosing a category resets the track.
class Forum::Thread::CountByCategory
  include Mandate

  initialize_with :categories, user: nil, mine: [], status: nil

  # { all: 12, categories: { category key => count } }
  def call
    {
      all: counts.values.sum,
      categories: categories.to_h do |category|
        [category.key, [category, *category.subcategories].sum { |c| counts.fetch(c.key, 0) }]
      end
    }
  end

  private
  # One query, grouped by category. Forum::Thread::Filter lists only the
  # threads the user can see.
  memoize
  def counts
    Forum::Thread::Filter.(user:, mine:, status:).group(:category).count.
      to_h { |category, count| [category&.key, count] }
  end
end
