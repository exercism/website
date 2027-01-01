class Forum::DiscourseImport::ImportNotifications
  include Mandate

  initialize_with :source, :users, output: nil

  def call
    last_id = 0
    loop do
      rows = source.unread_notifications_after(last_id, Forum::DiscourseImport::NOTIFICATIONS_BATCH_SIZE,
        Forum::DiscourseImport::NOTIFICATION_TYPES.keys)
      break if rows.empty?

      users.load(rows.pluck(:user_id))
      import_batch(rows)
      last_id = rows.last[:id]
      log "Notifications up to #{last_id}: #{stats[:notifications_imported].values.sum} imported"
    end
    stats
  end

  private
  def import_batch(rows)
    topic_ids = rows.pluck(:topic_id).uniq
    threads = Forum::Thread.where(id: topic_ids, discourse_id: topic_ids).index_by(&:id)
    posts = Forum::Post.where(thread_id: threads.keys, number: rows.pluck(:post_number).uniq).
      index_by { |post| [post.thread_id, post.number] }

    rows.each { |row| import(row, threads[row[:topic_id]], posts[[row[:topic_id], row[:post_number]]]) }
  end

  def import(row, thread, post)
    user_id = users[row[:user_id]]
    return count_left_out if thread.nil? || post.nil? || SKIPPED_USER_IDS.include?(user_id)

    kind = kind(row)
    user = Forum::Post::RetrieveNotifiableUsers.(post, [user_id], skip_notified: kind != :forum_thread).first
    return count_left_out if user.nil?
    return count_left_out if kind == :forum_post && unread_about_thread?(user, thread)

    notification = build(kind, user, thread, post, row[:created_at])
    return count_left_out if User::Notification.exists?(uniqueness_key: notification.generate_uniqueness_key!)

    notification.save!
    stats[:notifications_imported][kind] += 1
  end

  # Treat "posted" about an opening post as a new thread, because Discourse sends it to the people who watch the category.
  def kind(row)
    kind = Forum::DiscourseImport::NOTIFICATION_TYPES.fetch(row[:notification_type])
    kind == :forum_post && row[:post_number] == 1 ? :forum_thread : kind
  end

  def build(kind, user, thread, post, created_at)
    params = kind == :forum_thread ? { thread:, watched_category_key: watched_category_key(user, thread) } : { post: }
    "user/notifications/#{kind}_notification".camelize.constantize.new(
      user:, params:,
      status: post.holds_notifications? ? :pending : :unread,
      email_status: :skipped,
      created_at:, updated_at: created_at
    )
  end

  def unread_about_thread?(user, thread)
    User::Notification.pending_or_unread.
      where(user:, type: User::Notifications::AboutForum::TYPES, path: User::Notifications::AboutForum.path_for(thread)).
      exists?
  end

  # Prefer the parent category, and fall back to the thread's own, because someone who watched on Discourse may watch neither here.
  def watched_category_key(user, thread)
    category = thread.category
    watched = Forum::CategoryWatch.where(user:, category: [category.parent, category].compact).map(&:category)
    (watched.find { |c| c != category } || category).key
  end

  def count_left_out = stats[:notifications_left_out] += 1

  memoize
  def stats = { notifications_imported: Hash.new(0), notifications_left_out: 0 }

  def log(message) = output&.puts(message)

  SKIPPED_USER_IDS = [User::GHOST_USER_ID, User::SYSTEM_USER_ID].freeze
  private_constant :SKIPPED_USER_IDS
end
