class Forum::Thread::CountUnseen
  include Mandate

  initialize_with :user, category: nil, track: nil, exercise: nil, locale: nil, mine: [], status: nil, per_category: nil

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
