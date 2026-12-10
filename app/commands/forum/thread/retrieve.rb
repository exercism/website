# The thread lists, in the order and page that the caller asks for. See
# Forum::Thread::Filter for the filters.
class Forum::Thread::Retrieve
  include Mandate

  initialize_with category: nil, track: nil, exercise: nil, order: :latest, page: 1, per: Forum::Thread::PER_PAGE,
    user: nil, mine: [], status: nil, filter: nil

  def call
    threads = Forum::Thread::Filter.(category:, track:, exercise:, user:, mine:, status:, filter:).
      includes(:track, :exercise, :first_post_status, user: :profile, last_post_user: :profile)
    sorted(threads).page(page).per(per)
  end

  private
  def sorted(threads)
    return threads.top_first if order.to_s == "top"

    # A thread is pinned in its category. All threads mixes every category, so
    # there a pinned thread sorts like any other.
    category ? threads.pinned_first.latest_first : threads.latest_first
  end
end
