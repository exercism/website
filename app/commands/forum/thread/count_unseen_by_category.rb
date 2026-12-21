class Forum::Thread::CountUnseenByCategory
  include Mandate

  initialize_with :categories, :user, per_category: nil

  def call
    return nil if user.nil?

    {
      all: counts.values.sum,
      categories: categories.to_h { |category| [category.key, count_in(category)] }
    }
  end

  private
  def count_in(category) = [category, *category.subcategories].sum { |c| counts.fetch(c.key, 0) }

  # A thread is never both unread and new, so adding them up counts it once.
  memoize
  def counts
    (per_category || Forum::Thread::CountUnseenPerCategory.(user)).values.
      reduce { |a, b| a.merge(b) { |_, x, y| x + y } }
  end
end
