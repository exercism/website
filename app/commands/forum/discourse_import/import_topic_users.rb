# Brings across Discourse's topic_users: how far each person has read each
# topic, and the topics they watched, tracked or muted. Without the readings, the
# Unread list would start empty for everyone, and the New list would hold
# every recent thread, including the ones people have already read.
#
# It reads the table in large batches and writes each batch with two
# statements, after the topics are imported. Rows for topics that weren't
# imported, and for people who became the ghost or system user, are left out.
#
# It can run again at any time. A reading only moves forwards, as with
# Forum::Thread::UpdateReading, so a reading made on our forum is never moved
# back. A watch or mute changes only if Discourse's choice is newer than the
# one we have. It doesn't touch views_count, which the import takes from
# Discourse's topic views.
#
# With missing_watches_only, it only adds the watches for topics someone
# tracked or watched on Discourse and has no watch or mute for here, and
# changes no reading. bin/rails forum:import_discourse_watches runs it that
# way, to add watches to a forum that is already in use.
class Forum::DiscourseImport::ImportTopicUsers
  include Mandate

  initialize_with :source, :users, output: nil, missing_watches_only: false

  def call
    last_id = 0
    loop do
      rows = source.topic_users_after(last_id, Forum::DiscourseImport::TOPIC_USERS_BATCH_SIZE)
      break if rows.empty?

      import_batch(rows)
      last_id = rows.last[:id]
      log "Topic users up to #{last_id}: #{stats[:readings_imported]} readings, #{stats[:watches_imported]} watches and mutes"
    end
    stats
  end

  private
  def import_batch(rows)
    users.load(rows.pluck(:user_id))
    rows = rows.filter_map do |row|
      user_id = users[row[:user_id]]
      row.merge(user_id:) unless SKIPPED_USER_IDS.include?(user_id)
    end

    stats[:readings_imported] += import_readings(rows) unless missing_watches_only
    stats[:watches_imported] += import_watches(rows)
  end

  # Discourse numbers the small actions it shows between posts ("closed this
  # topic") and deleted posts too, so a reading can be past the last post we
  # imported. A reading is cut back to the thread's last_post_number, which
  # keeps Discourse's highest number. That keeps a reading that was at the end
  # of the topic on Discourse at the end here, which is what moderators'
  # unread checks compare with, and the next post written here takes the
  # number after it, so it shows as unread. Members compare with
  # last_visible_post_number, so a reading past it still counts as read.
  def import_readings(rows)
    rows = rows.select { |row| row[:last_read_post_number].to_i.positive? }.
      group_by { |row| row.values_at(:user_id, :topic_id) }.
      map { |_, same| same.max_by { |row| row[:last_read_post_number] } }
    return 0 if rows.empty?

    execute(<<~SQL, rows, :last_read_post_number, :first_visited_at, :last_visited_at)
      INSERT INTO forum_thread_readings (user_id, thread_id, last_read_post_number, created_at, updated_at)
      SELECT r.user_id, t.id,
             LEAST(r.value, t.last_post_number),
             r.created_at, r.updated_at
      FROM #{rows_sql('int')} AS r(user_id, thread_id, value, created_at, updated_at)
      JOIN forum_threads t ON t.id = r.thread_id AND t.discourse_id = r.thread_id
      ON CONFLICT (user_id, thread_id) DO UPDATE
      SET last_read_post_number = EXCLUDED.last_read_post_number, updated_at = EXCLUDED.updated_at
      WHERE forum_thread_readings.last_read_post_number < EXCLUDED.last_read_post_number
    SQL
  end

  def import_watches(rows)
    rows = rows.select { |row| WATCH_LEVELS.key?(row[:notification_level]) }.
      map { |row| row.merge(watching: WATCH_LEVELS[row[:notification_level]]) }.
      group_by { |row| row.values_at(:user_id, :topic_id) }.
      map { |_, same| same.max_by { |row| row[:notification_changed_at] || Time.current } }
    rows = rows.select { |row| row[:watching] } if missing_watches_only
    return 0 if rows.empty?

    changed = execute(<<~SQL, rows, :watching, :notification_changed_at, :notification_changed_at)
      INSERT INTO forum_thread_watches (user_id, thread_id, watching, created_at, updated_at)
      SELECT r.user_id, t.id, r.value, r.created_at, r.updated_at
      FROM #{rows_sql('boolean')} AS r(user_id, thread_id, value, created_at, updated_at)
      JOIN forum_threads t ON t.id = r.thread_id AND t.discourse_id = r.thread_id
      #{watch_conflict_sql}
    SQL
    Forum::Thread::UpdateWatchersCount.(rows.pluck(:topic_id)) if changed.positive?
    changed
  end

  def watch_conflict_sql
    return "ON CONFLICT (user_id, thread_id) DO NOTHING" if missing_watches_only

    <<~SQL
      ON CONFLICT (user_id, thread_id) DO UPDATE
      SET watching = EXCLUDED.watching, updated_at = EXCLUDED.updated_at
      WHERE forum_thread_watches.watching <> EXCLUDED.watching
        AND forum_thread_watches.updated_at < EXCLUDED.updated_at
    SQL
  end

  # Runs one of the statements above with the rows as five arrays, and
  # returns how many rows it inserted or changed. If Discourse has no time
  # for a row, it uses the current time.
  def execute(sql, rows, value, created_at, updated_at)
    now = Time.current
    columns = [
      rows.pluck(:user_id),
      rows.pluck(:topic_id),
      rows.pluck(value),
      rows.map { |row| (row[created_at] || now).utc.to_fs(:db) },
      rows.map { |row| (row[updated_at] || now).utc.to_fs(:db) }
    ]
    connection = ActiveRecord::Base.connection
    connection.exec_update(sql, "Discourse import", columns.map { |values| array_bind(values) })
  end

  # The five arrays as a table: user id, thread id, the value, created_at
  # and updated_at.
  def rows_sql(value_type) = "unnest($1::bigint[], $2::bigint[], $3::#{value_type}[], $4::timestamp[], $5::timestamp[])"

  def array_bind(values)
    ActiveRecord::Relation::QueryAttribute.new("values", PG::TextEncoder::Array.new.encode(values), ActiveRecord::Type::String.new)
  end

  memoize
  def stats = { readings_imported: 0, watches_imported: 0 }

  def log(message) = output&.puts(message)

  WATCH_LEVELS = {
    Forum::DiscourseImport::WATCHING_LEVEL => true,
    Forum::DiscourseImport::TRACKING_LEVEL => true,
    Forum::DiscourseImport::MUTED_LEVEL => false
  }.freeze
  SKIPPED_USER_IDS = [User::GHOST_USER_ID, User::SYSTEM_USER_ID].freeze
  private_constant :WATCH_LEVELS, :SKIPPED_USER_IDS
end
