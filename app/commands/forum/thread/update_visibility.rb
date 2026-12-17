# Works out whether a thread is in everyone's lists, and stores it in
# forum_threads.visible, so lists, counts and searches only read the flag.
#
# A thread is held back from others if its author is in purgatory, or its
# opening post is waiting for Jev, flagged or by a disabled author. It
# still shows once someone other than its author has a reply that others see
# as normal, so the people who replied can get back to it. Its author and
# moderators can always open it (see Forum::Thread.visible_to), and
# Forum::Thread.listed_for decides which moderators' lists it is in.
#
# Every event that can change the answer calls this. A caller that already
# knows the answer passes visibility:, and it is stored as it is.
# Forum::Thread::UpdateVisibilities works out the same rule in SQL for many
# threads at once.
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
  # Most threads have nothing held, so their replies are never looked at.
  def determine_visibility
    return true unless opening_post_held? || author_held?

    thread.shown_replies_by_others?
  end

  def opening_post_held?
    Forum::Post.where(thread_id: thread.id, number: 1).pick(:moderation_status).in?(HELD_OPENING_POST_STATUSES)
  end

  # The author is loaded again, as the thread's copy may be from before their
  # status changed.
  def author_held? = thread.held_by_author?(User.find(thread.user_id))
end
