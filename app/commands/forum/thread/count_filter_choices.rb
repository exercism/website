# How many threads each choice in the list's "Filter" dropdown would show, with the
# list's other filters applied. Each "mine" choice is counted on its own, with the
# status kept, and each status with the "mine" choices kept, so each number is
# what the list would show if only that choice changed.
class Forum::Thread::CountFilterChoices
  include Mandate

  initialize_with :user, category: nil, track: nil, exercise: nil, locale: nil, mine: [], status: nil, filter: nil

  # { mine: { "started" => 2, ... }, status: { "resolved" => 4, "unresolved" => 6 } }
  def call
    {
      mine: Forum::Thread::Filter::MINE.index_with { |choice| count(mine: [choice], status:) },
      status: Forum::Thread::Filter::STATUSES.index_with { |choice| count(mine:, status: choice) }
    }
  end

  private
  def count(mine:, status:)
    Forum::Thread::Filter.(category:, track:, exercise:, locale:, user:, mine:, status:, filter:).count
  end
end
