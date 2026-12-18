class Forum::Thread::Retrieve
  include Mandate

  initialize_with category: nil, track: nil, exercise: nil, locale: nil, order: :latest, page: 1, per: Forum::Thread::PER_PAGE,
    user: nil, mine: [], status: nil, filter: nil

  def call
    # Forum::SerializeThreads loads the users in one query, so they aren't included here.
    threads = Forum::Thread::Filter.(category:, track:, exercise:, locale:, user:, mine:, status:, filter:).
      includes(:track, :exercise, :first_post_status)
    sorted(threads).page(page).per(per)
  end

  private
  def sorted(threads)
    return threads.top_first if order.to_s == "top"

    category ? threads.pinned_first(category).latest_first : threads.latest_first
  end
end
