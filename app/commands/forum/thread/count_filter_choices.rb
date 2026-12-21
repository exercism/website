class Forum::Thread::CountFilterChoices
  include Mandate

  initialize_with :user, category: nil, track: nil, exercise: nil, locale: nil, mine: [], status: nil, filter: nil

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
