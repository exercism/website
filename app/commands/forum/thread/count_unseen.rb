# How many threads are in the user's Unread and New lists, with the list's other
# filters applied, for the counts in its tabs.
class Forum::Thread::CountUnseen
  include Mandate

  initialize_with :user, category: nil, track: nil, exercise: nil, mine: [], status: nil

  # { "unread" => 4, "new" => 3 }, or nil with no user.
  def call
    return nil if user.nil?

    Forum::Thread::Filter::PERSONAL_FILTERS.index_with do |filter|
      Forum::Thread::Filter.(category:, track:, exercise:, user:, mine:, status:, filter:).count
    end
  end
end
