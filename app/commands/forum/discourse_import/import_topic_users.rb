class Forum::DiscourseImport::ImportTopicUsers
  include Mandate

  initialize_with :source, :users, output: nil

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

    stats[:readings_imported] += import_readings(rows)
    stats[:watches_imported] += import_watches(rows)
  end

  # Cap each reading at the thread's last post, because Discourse numbers small actions and deleted posts too.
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
    return 0 if rows.empty?

    changed = execute(<<~SQL, rows, :watching, :notification_changed_at, :notification_changed_at)
      INSERT INTO forum_thread_watches (user_id, thread_id, watching, created_at, updated_at)
      SELECT r.user_id, t.id, r.value, r.created_at, r.updated_at
      FROM #{rows_sql('boolean')} AS r(user_id, thread_id, value, created_at, updated_at)
      JOIN forum_threads t ON t.id = r.thread_id AND t.discourse_id = r.thread_id
      ON CONFLICT (user_id, thread_id) DO UPDATE
      SET watching = EXCLUDED.watching, updated_at = EXCLUDED.updated_at
      WHERE forum_thread_watches.watching <> EXCLUDED.watching
        AND forum_thread_watches.updated_at < EXCLUDED.updated_at
    SQL
    Forum::Thread::UpdateWatchersCount.(rows.pluck(:topic_id)) if changed.positive?
    changed
  end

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

  def rows_sql(value_type) = "unnest($1::bigint[], $2::bigint[], $3::#{value_type}[], $4::timestamp[], $5::timestamp[])"

  def array_bind(values)
    ActiveRecord::Relation::QueryAttribute.new("values", PG::TextEncoder::Array.new.encode(values), ActiveRecord::Type::String.new)
  end

  memoize
  def stats = { readings_imported: 0, watches_imported: 0 }

  def log(message) = output&.puts(message)

  WATCH_LEVELS = {
    Forum::DiscourseImport::WATCHING_LEVEL => true,
    Forum::DiscourseImport::MUTED_LEVEL => false
  }.freeze
  SKIPPED_USER_IDS = [User::GHOST_USER_ID, User::SYSTEM_USER_ID].freeze
  private_constant :WATCH_LEVELS, :SKIPPED_USER_IDS
end
