# Moves a moderator's chosen replies out of a thread, to the end of another
# thread or to a new one. For a new thread, pass an unsaved Forum::Thread with
# its title and category. The first moved post becomes its opening post, and
# that post's author becomes its author.
#
# A post moves by changing its thread and number. Its id stays the same, so its
# likes, edit history, review items, uploads and the replies to it go with it.
# The moved posts keep their order, after the destination's last post. The
# posts left behind are numbered again from 1, in their order, so the source
# has no gaps. Old links to the renumbered posts aren't redirected.
#
# Both threads are locked only while the posts move. Their counts are worked
# out afterwards, each under its own short lock, and their last posters in a job.
class Forum::Thread::MovePosts
  include Mandate

  initialize_with :thread, :post_ids, :destination

  def call
    ActiveRecord::Base.transaction do
      lock_threads!
      check_threads!
      check_posts!
      create_destination!
      move_posts!
      renumber_source!
      clear_answer!
    end
    update_counts!
    destination.reload
  end

  private
  # Locking in id order means two moves between the same threads wait for each
  # other, and never deadlock. A new destination doesn't exist yet, so nobody
  # else can be holding it.
  def lock_threads! = [thread, destination].select(&:persisted?).sort_by(&:id).each(&:lock!)

  def check_threads!
    raise Forum::MoveToSameThreadError if destination.id == thread.id
    raise Forum::ThreadDeletedError if thread.deleted? || destination.deleted?
  end

  def check_posts!
    raise Forum::PostNotInThreadError if posts.empty? || posts.size != post_ids.uniq.size
    raise Forum::OpeningPostNotMovableError if posts.any? { |post| post.number == 1 }
    raise Forum::PostDeletedError if posts.any?(&:deleted?)
    raise Forum::PostPendingModerationError unless posts.all?(&:shown_to_others?)
  end

  def create_destination!
    return if destination.persisted?

    destination.update!(
      user_id: posts.first.user_id,
      created_at: posts.first.created_at,
      last_posted_at: posts.last.created_at,
      last_post_user_id: posts.last.user_id
    )
  end

  # The destination's numbers after its last post are free, so each post can
  # take its new number straight away.
  def move_posts!
    start = destination.last_post_number
    posts.each.with_index(start + 1) do |post, number|
      post.update_columns(thread_id: destination.id, number:)
    end
  end

  # Postgres checks the unique index on (thread_id, number) row by row, so the
  # posts that change number take it as a negative number first.
  def renumber_source!
    Forum::Post.connection.exec_update(ActiveRecord::Base.sanitize_sql_array([RENUMBER_SQL, { thread_id: thread.id }]))
    Forum::Post.where(thread_id: thread.id).where("number < 0").update_all("number = -number")
  end

  def clear_answer!
    return unless posts.any? { |post| post.id == thread.resolution_post_id }

    Forum::Thread::UnmarkResolution.(thread)
  end

  def update_counts! = [thread, destination].each { |changed| Forum::Thread::UpdateCounts.(changed) }

  memoize
  def posts = thread.posts.where(id: post_ids).includes(:user).to_a

  RENUMBER_SQL = <<~SQL.squish.freeze
    UPDATE forum_posts SET number = -ordered.position
    FROM (
      SELECT id, ROW_NUMBER() OVER (ORDER BY number) AS position
      FROM forum_posts WHERE thread_id = :thread_id
    ) ordered
    WHERE forum_posts.id = ordered.id AND forum_posts.number <> ordered.position
  SQL
  private_constant :RENUMBER_SQL
end
