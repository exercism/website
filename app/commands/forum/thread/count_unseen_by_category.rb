# How many threads wait for the user in each top-level category, and in all the
# ones they can see: their unread threads and their new ones. A category counts
# its subcategories' threads, as its list does. No other filter applies.
class Forum::Thread::CountUnseenByCategory
  include Mandate

  initialize_with :categories, :user

  # { all: 12, categories: { category key => count } }, or nil with no user.
  def call
    return nil if user.nil?

    {
      all: counts.values.sum,
      categories: categories.to_h { |category| [category.key, count_in(category)] }
    }
  end

  private
  def count_in(category) = [category, *category.subcategories].sum { |c| counts.fetch(c.key, 0) }

  # Each thread's own category. A thread is never both unread and new.
  memoize
  def counts
    Forum::Thread::Filter::PERSONAL_FILTERS.
      map { |filter| Forum::Thread::Filter.(user:, filter:).group(:category).count }.
      reduce { |a, b| a.merge(b) { |_, x, y| x + y } }.
      to_h { |category, count| [category&.key, count] }
  end
end
