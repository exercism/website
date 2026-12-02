# The public thread lists. Staff-only categories appear only when a staff
# member asks for one by name, so the result is the same for every visitor.
class Forum::Thread::Retrieve
  include Mandate

  initialize_with category: nil, tag: nil, order: :latest, page: 1, per: Forum::Thread::PER_PAGE,
    include_staff_only: false

  def call
    threads = (include_staff_only ? Forum::Thread.all : Forum::Thread.public_only).not_deleted.
      includes(:category, :tags, user: :profile, last_post_user: :profile)
    threads = threads.where(category_id: category_ids) if category
    threads = threads.where(id: tag.thread_tags.select(:thread_id)) if tag
    threads = order.to_s == "top" ? threads.top_first : threads.latest_first
    threads.page(page).per(per)
  end

  private
  # A parent category's list includes its subcategories' threads.
  def category_ids = [category.id, *category.subcategories.pluck(:id)]
end
