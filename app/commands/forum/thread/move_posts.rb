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
      drop_reply_links!
      clear_answer!
    end
    # Update the counts and visibility after the transaction, so the threads stay locked only while the posts move.
    update_counts!
    update_visibility!
    delete_emptied_from_thread!
    reload_to_thread
  end

  private
  # Lock the threads in id order, so two moves between the same threads can't deadlock.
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

    @created_to_thread = true
    to_thread.update!(
      user_id: posts.first.user_id,
      created_at: posts.first.created_at,
      last_posted_at: posts.last.created_at,
      last_post_user_id: posts.last.user_id
    )
  end

  def move_posts!
    start = to_thread.last_post_number
    posts.each.with_index(start + 1) do |post, number|
      post.update_columns(thread_id: to_thread.id, number:)
    end
    to_thread.update_columns(last_post_number: start + posts.size, reputation_awarded: false)
  end

  def drop_reply_links!
    moved_ids = posts.map(&:id)
    Forum::Post.where(id: moved_ids).where.not(reply_to_post_id: moved_ids).update_all(reply_to_post_id: nil)
    Forum::Post.where(reply_to_post_id: moved_ids).where.not(id: moved_ids).update_all(reply_to_post_id: nil)
  end

  def clear_answer!
    return unless posts.any? { |post| post.id == from_thread.resolution_post_id }

    Forum::Thread::UnmarkResolution.(from_thread)
  end

  def update_counts! = [from_thread, to_thread].each { |changed| Forum::Thread::UpdateCounts.(changed) }

  # Pass visibility: true when the moved posts list the destination.
  # Every moved post is shown to others, so a new thread, or a moved reply by someone other than its author, lists it.
  def update_visibility!
    Forum::Thread::UpdateVisibility.(from_thread)
    return Forum::Thread::UpdateVisibility.(to_thread, visibility: true) if listed_by_moved_posts?

    Forum::Thread::UpdateVisibility.(to_thread)
  end

  def listed_by_moved_posts? = @created_to_thread || posts.any? { |post| post.user_id != to_thread.user_id }

  def delete_emptied_from_thread!
    return if from_thread.posts.where(number: 1).not_deleted.exists?
    return if from_thread.replied_to_by_others?

    Forum::Thread::Delete.(from_thread)
  end

  def reload_to_thread = to_thread.reload

  memoize
  def posts = from_thread.posts.where(id: post_ids).includes(:user).to_a
end
