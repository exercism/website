# How many threads match the mine and status filters in each top-level category, and in all
# of the public ones. A category counts its subcategories' threads, as its list
# does. The counts leave out the track filter, because choosing a category
# resets the track.
class Forum::Thread::CountByCategory
  include Mandate

  initialize_with :categories, user: nil, mine: [], status: nil

  # { all: 12, categories: { category id => count } }
  def call
    {
      all: count.(nil),
      categories: categories.to_h { |category| [category.id, count.(category)] }
    }
  end

  private
  def count
    lambda do |category|
      Forum::Thread::Filter.(category:, include_restricted: !!category&.restricted?, user:, mine:, status:).count
    end
  end
end
