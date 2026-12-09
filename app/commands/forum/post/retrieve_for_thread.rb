# One page of a thread's posts, in order, as listed for the user (see
# Forum::Post.listed_for). Deleted replies are included, and show as
# placeholders. With post_number, it returns the page that holds that post,
# or the last page if the number is past the thread's last post.
class Forum::Post::RetrieveForThread
  include Mandate

  initialize_with :thread, user: nil, page: nil, post_number: nil, per: Forum::Post::PER_PAGE

  def call
    posts.includes(:reply_to_post, user: :profile).page(page_number).per(per)
  end

  private
  memoize
  def posts = thread.posts.listed_for(user)

  def page_number
    return [page.to_i, 1].max if post_number.blank?

    posts_before = posts.where("number < ?", post_number.to_i).count
    [(posts_before / per) + 1, last_page].min
  end

  def last_page = [(posts.count.to_f / per).ceil, 1].max
end
