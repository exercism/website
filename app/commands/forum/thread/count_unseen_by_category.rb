# How many threads wait for the user in each top-level category, and in all the
# ones they can see: their unread threads and their new ones. A category counts
# its subcategories' threads, as its list does. No other filter applies.
#
# A page that also counts its tabs passes the counts from
# CountUnseenPerCategory as per_category, so the threads are counted once.
class Forum::Thread::CountUnseenByCategory
  include Mandate

  initialize_with :categories, :user, per_category: nil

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

  # Each category's own threads. A thread is never both unread and new.
  memoize
  def counts
    (per_category || Forum::Thread::CountUnseenPerCategory.(user)).values.
      reduce { |a, b| a.merge(b) { |_, x, y| x + y } }
  end
end
