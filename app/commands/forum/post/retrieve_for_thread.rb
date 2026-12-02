# One page of a thread's posts, in order, deleted replies included (they show
# as placeholders). With post_number, it returns the page that holds that post.
class Forum::Post::RetrieveForThread
  include Mandate

  initialize_with :thread, page: nil, post_number: nil, per: Forum::Post::PER_PAGE

  def call
    thread.posts.includes(:reply_to_post, user: :profile).page(page_number).per(per)
  end

  private
  def page_number
    return (thread.posts.where("number < ?", post_number.to_i).count / per) + 1 if post_number.present?

    [page.to_i, 1].max
  end
end
