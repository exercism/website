# The thread lists, in the order and page that the caller asks for. See
# Forum::Thread::Filter for the filters.
class Forum::Thread::Retrieve
  include Mandate

  initialize_with category: nil, track: nil, exercise: nil, order: :latest, page: 1, per: Forum::Thread::PER_PAGE,
    include_restricted: false, user: nil, mine: [], status: nil, filter: nil

  def call
    threads = Forum::Thread::Filter.(category:, track:, exercise:, include_restricted:, user:, mine:, status:, filter:).
      includes({ category: :parent }, :track, :exercise, user: :profile, last_post_user: :profile)
    threads = order.to_s == "top" ? threads.top_first : threads.latest_first
    threads.page(page).per(per)
  end
end
