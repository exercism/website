# One page of a thread's posts that the user can see, in order. With
# post_number, it returns the page that holds that post, or the page where it
# would be if the user can't see it.
class Forum::Post::RetrieveForThread
  include Mandate

  initialize_with :thread, :user, page: nil, post_number: nil, per: Forum::Post::PER_PAGE

  def call
    posts.includes(:reply_to_post, user: :profile).page(page_number).per(per)
  end

  private
  def posts = thread.posts.visible_to(user)

  # Deleted posts leave gaps in the numbers, so the page comes from how many
  # visible posts come before this one.
  def page_number
    return (posts.where("number < ?", post_number.to_i).count / per) + 1 if post_number.present?

    [page.to_i, 1].max
  end
end
