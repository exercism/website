class Forum::Thread::CountUnseenPerCategory
  include Mandate

  initialize_with :user

  def call
    return nil if user.nil?

    Forum::Thread::Filter::PERSONAL_FILTERS.index_with do |filter|
      Forum::Thread::Filter.(user:, filter:).group(:category).count.to_h { |category, count| [category&.key, count] }
    end
  end
end
