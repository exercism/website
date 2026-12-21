class Forum::Thread::UpdateVisibility
  include Mandate

  HELD_OPENING_POST_STATUSES = [*Forum::Post::AWAITING_CHECK_STATUSES, :flagged, :author_disabled].map(&:to_s).freeze

  initialize_with :thread, visibility: nil

  def call
    visible = visibility.nil? ? determine_visibility : visibility
    return if thread.visible == visible

    thread.update_column(:visible, visible)
  end

  private
  # Forum::Thread::UpdateVisibilities has the same rule in SQL.
  def determine_visibility
    return true unless opening_post_held? || author_held?

    thread.shown_replies_by_others?
  end

  def opening_post_held?
    Forum::Post.where(thread_id: thread.id, number: 1).pick(:moderation_status).in?(HELD_OPENING_POST_STATUSES)
  end

  # The thread's copy of the author may be from before their status changed.
  def author_held? = thread.held_by_author?(User.find(thread.user_id))
end
