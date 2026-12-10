# Moves a moderator's chosen replies out of a thread, to the end of another
# thread or to a new one. For a new thread, pass an unsaved Forum::Thread with
# its title and category. The first moved post becomes its opening post, and
# that post's author becomes its author.
#
# A post moves by changing its thread and number. Its id stays the same, so its
# likes, edit history, review items, uploads and the replies to it go with it.
# The moved posts keep their order, after the destination's last post. The
# posts left behind keep their numbers, so the source has gaps where the moved
# posts were, as it does where posts were deleted.
#
# Both threads are locked only while the posts move. Their counts are worked
# out afterwards, each under its own short lock, and their last posters in a job.
class Forum::Thread::MovePosts
  include Mandate

  initialize_with :post_ids, :from_thread, :to_thread

  def call
    ActiveRecord::Base.transaction do
      lock_threads!
      check_threads!
      check_posts!
      create_to_thread!
      move_posts!
      clear_answer!
    end
    update_counts!
    reload_to_thread
  end

  private
  # Locking in id order means two moves between the same threads wait for each
  # other, and never deadlock. A new thread doesn't exist yet, so nobody else
  # can be holding it.
  def lock_threads! = [from_thread, to_thread].select(&:persisted?).sort_by(&:id).each(&:lock!)

  def check_threads!
    raise Forum::MoveToSameThreadError if to_thread.id == from_thread.id
  end

  def check_posts!
    raise Forum::PostNotInThreadError if posts.empty? || posts.size != post_ids.uniq.size
    raise Forum::OpeningPostNotMovableError if posts.any? { |post| post.number == 1 }
    raise Forum::PostPendingModerationError unless posts.all?(&:shown_to_others?)
  end

  def create_to_thread!
    return if to_thread.persisted?

    to_thread.update!(
      user_id: posts.first.user_id,
      created_at: posts.first.created_at,
      last_posted_at: posts.last.created_at,
      last_post_user_id: posts.last.user_id
    )
  end

  # The numbers after the destination's last post number are free, so each post
  # can take its new number straight away. The source keeps its last post
  # number, so the moved posts' old numbers are never given out again.
  def move_posts!
    start = to_thread.last_post_number
    posts.each.with_index(start + 1) do |post, number|
      post.update_columns(thread_id: to_thread.id, number:)
    end
    to_thread.update_column(:last_post_number, start + posts.size)
  end

  def clear_answer!
    return unless posts.any? { |post| post.id == from_thread.resolution_post_id }

    Forum::Thread::UnmarkResolution.(from_thread)
  end

  def update_counts! = [from_thread, to_thread].each { |changed| Forum::Thread::UpdateCounts.(changed) }
  def reload_to_thread = to_thread.reload

  memoize
  def posts = from_thread.posts.where(id: post_ids).includes(:user).to_a
end
