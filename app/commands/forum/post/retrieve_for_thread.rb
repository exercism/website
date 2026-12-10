# One page of a thread's posts, in order, as listed for the user (see
# Forum::Post.listed_for). With post_number, it returns the page that holds that post,
# or the last page if the number is past the thread's last post.
class Forum::Post::RetrieveForThread
  include Mandate

  initialize_with :thread, user: nil, page: nil, post_number: nil, per: Forum::Post::PER_PAGE

  def call
    paged = posts.includes({ reply_to_post: :user }, user: :profile).page(page_number).per(per)
    total = total_count
    paged.extending(Module.new { define_method(:total_count) { |*| total } })
  end

  private
  memoize
  def posts = thread.posts.listed_for(user)

  def page_number
    return [page.to_i, 1].max if post_number.blank?

    posts_before = posts.where("number < ?", post_number.to_i).count
    [(posts_before / per) + 1, last_page].min
  end

  def last_page = [(total_count.to_f / per).ceil, 1].max

  # A viewer who sees what everyone sees can use the thread's posts_count, so
  # the posts aren't counted. Moderators, and the authors of replies that
  # others don't see, see more.
  memoize
  def total_count
    return posts.count if Forum.moderator?(user)
    return posts.count if user && posts.where(user_id: user.id).where.not(Forum::Post.listed_for_sql(nil)).exists?

    thread.posts_count
  end
end
