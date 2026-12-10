# How many of the user's unread threads and new threads are in each category,
# counted by each thread's own category, so a parent category's count leaves
# out its areas. No other filter applies. CountUnseenByCategory and
# CountUnseen add these up, so a list counts the user's threads only once.
class Forum::Thread::CountUnseenPerCategory
  include Mandate

  initialize_with :user

  # { "unread" => { "programming" => 3 }, "new" => { "off_topic" => 1 } }, or
  # nil with no user.
  def call
    return nil if user.nil?

    Forum::Thread::Filter::PERSONAL_FILTERS.index_with do |filter|
      Forum::Thread::Filter.(user:, filter:).group(:category).count.to_h { |category, count| [category&.key, count] }
    end
  end
end
