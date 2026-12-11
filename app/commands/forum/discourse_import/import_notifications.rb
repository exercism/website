# Brings across the notifications people had waiting on Discourse, so they
# find them here as unread. Only unread notifications about a post in an
# imported topic come across (see Forum::DiscourseImport::NOTIFICATION_TYPES):
# mentions and quotes become mentions, replies and new posts in a watched
# topic become new posts, and a new topic in a watched category becomes a new
# thread.
#
# Our rules about who hears about a post apply (see
# Forum::Post::RetrieveNotifiableUsers): nobody hears about a post they can't
# see, their own post or a thread they muted, and each person hears about a
# post once. Someone who has an unread notification about a thread gets no
# more new-post notifications about it, as in Forum::Post::NotifyThreadWatchers.
# A notification about a post held for moderation waits with it, as any other.
#
# Nothing is emailed. The notifications are saved as they are, with their
# emails marked as skipped, so no User::Notification::Activate or SendEmail
# job is queued. It can run again: a notification already brought across, or
# one read here since, isn't made again.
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

  # Discourse sends "posted" about an opening post to the people who watch
  # the topic's category.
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

  # The category the user watches here, the area's parent winning as in
  # Forum::Thread::NotifyCategoryWatchers. Someone who watched the topic's
  # category or tag on Discourse may watch nothing here.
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
