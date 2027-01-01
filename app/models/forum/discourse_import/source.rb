class Forum::DiscourseImport::Source
  def initialize(connection, schema: "public")
    @connection = connection
    @schema = connection.quote_ident(schema)
    @types = PG::BasicTypeMapForResults.new(connection).tap do |map|
      # Read Discourse's timestamps as UTC, because it stores UTC times without a time zone.
      map.add_coder(PG::TextDecoder::TimestampUtc.new(name: "timestamp", oid: TIMESTAMP_OID))
    end
  end

  def categories
    query(<<~SQL)
      SELECT c.id, c.topic_id,
             CASE WHEN p.id IS NULL THEN c.slug ELSE p.slug || '/' || c.slug END AS path,
             c.read_restricted OR COALESCE(p.read_restricted, FALSE) AS read_restricted
      FROM #{table(:categories)} c
      LEFT JOIN #{table(:categories)} p ON p.id = c.parent_category_id
    SQL
  end

  def topic_ids_after(id, limit, private_messages:)
    archetypes = private_messages ? %w[regular private_message] : %w[regular]
    query(<<~SQL, [id, array(archetypes), limit]).map { |row| row[:id] }
      SELECT id FROM #{table(:topics)}
      WHERE id > $1 AND archetype = ANY($2::text[])
        AND id NOT IN (SELECT topic_id FROM #{table(:categories)} WHERE topic_id IS NOT NULL)
      ORDER BY id
      LIMIT $3
    SQL
  end

  def topics(ids)
    query(<<~SQL, [array(ids)])
      SELECT t.id, t.title, t.slug, t.user_id, t.category_id, t.archetype, t.visible, t.closed, t.archived,
             t.pinned_at, t.pinned_until, t.deleted_at, t.views, t.created_at, t.updated_at,
             GREATEST(
               t.updated_at,
               (SELECT MAX(p.updated_at) FROM #{table(:posts)} p WHERE p.topic_id = t.id),
               (SELECT MAX(pa.updated_at) FROM #{table(:post_actions)} pa
                  JOIN #{table(:posts)} p ON p.id = pa.post_id WHERE p.topic_id = t.id),
               (SELECT MAX(pv.updated_at) FROM #{table(:poll_votes)} pv
                  JOIN #{table(:polls)} pl ON pl.id = pv.poll_id
                  JOIN #{table(:posts)} p ON p.id = pl.post_id WHERE p.topic_id = t.id)
             ) AS changed_at
      FROM #{table(:topics)} t
      WHERE t.id = ANY($1::int[])
    SQL
  end

  def tag_names(topic_ids)
    query(<<~SQL, [array(topic_ids)]).group_by { |row| row[:topic_id] }.transform_values { |rows| rows.map { |row| row[:name] } }
      SELECT tt.topic_id, t.name
      FROM #{table(:topic_tags)} tt
      JOIN #{table(:tags)} t ON t.id = tt.tag_id
      WHERE tt.topic_id = ANY($1::int[])
    SQL
  end

  # Return every post type, because ImportTopic reads when a topic was closed from its small actions.
  def posts(topic_ids)
    query(<<~SQL, [array(topic_ids)])
      SELECT id, topic_id, post_number, user_id, raw, post_type, action_code, reply_to_post_number,
             hidden, hidden_at, user_deleted, deleted_at, created_at, updated_at
      FROM #{table(:posts)}
      WHERE topic_id = ANY($1::int[])
      ORDER BY topic_id, post_number
    SQL
  end

  def revisions(post_ids)
    query(<<~SQL, [array(post_ids)])
      SELECT post_id, number, user_id, modifications, hidden, created_at
      FROM #{table(:post_revisions)}
      WHERE post_id = ANY($1::int[])
      ORDER BY post_id, number
    SQL
  end

  # Treat a missing row as true, because Discourse keeps no row for a setting left at its default.
  def edit_history_public?
    row = query(<<~SQL, ["edit_history_visible_to_public"]).first
      SELECT value FROM #{table(:site_settings)} WHERE name = $1
    SQL
    row.nil? || !%w[f false 0].include?(row[:value].to_s.strip.downcase)
  end

  def likes(post_ids)
    query(<<~SQL, [array(post_ids), Forum::DiscourseImport::LIKE_ACTION_TYPE_ID])
      SELECT post_id, user_id, created_at
      FROM #{table(:post_actions)}
      WHERE post_id = ANY($1::int[]) AND post_action_type_id = $2 AND deleted_at IS NULL
      ORDER BY created_at
    SQL
  end

  def polls(post_ids)
    polls = query(<<~SQL, [array(post_ids)])
      SELECT pl.id, pl.post_id, pl.name, pl.results,
             COALESCE(pl.anonymous_voters, 0) +
               (SELECT COUNT(DISTINCT pv.user_id) FROM #{table(:poll_votes)} pv WHERE pv.poll_id = pl.id) AS voters
      FROM #{table(:polls)} pl
      WHERE pl.post_id = ANY($1::int[])
    SQL
    return {} if polls.empty?

    options = query(<<~SQL, [array(polls.pluck(:id))]).group_by { |row| row[:poll_id] }
      SELECT po.poll_id, po.html,
             COALESCE(po.anonymous_votes, 0) +
               (SELECT COUNT(*) FROM #{table(:poll_votes)} pv WHERE pv.poll_option_id = po.id) AS votes
      FROM #{table(:poll_options)} po
      WHERE po.poll_id = ANY($1::int[])
      ORDER BY po.id
    SQL
    polls.group_by { |poll| poll[:post_id] }.transform_values do |rows|
      rows.map do |poll|
        poll_options = options.fetch(poll[:id], []).map { |option| option.slice(:html, :votes) }
        poll.slice(:name, :results, :voters).merge(options: poll_options)
      end
    end
  end

  # Read the answers from whichever of the three places the discourse-solved plugin has used over the years.
  def answers(topic_ids)
    rows = query(answers_sql, [array(topic_ids)])
    rows.each_with_object({}) { |row, answers| answers[row[:topic_id]] = row.slice(:post_id, :updated_at) }
  end

  def topic_users_after(id, limit)
    query(<<~SQL, [id, limit, Forum::DiscourseImport::MUTED_LEVEL, Forum::DiscourseImport::WATCHING_LEVEL])
      SELECT id, user_id, topic_id, last_read_post_number, notification_level, first_visited_at,
             COALESCE(notifications_changed_at, last_visited_at, first_visited_at) AS notification_changed_at,
             last_visited_at
      FROM #{table(:topic_users)}
      WHERE id > $1 AND (last_read_post_number > 0 OR notification_level IN ($3, $4))
      ORDER BY id
      LIMIT $2
    SQL
  end

  def drafts_after(id, limit)
    query(<<~SQL, [id, limit])
      SELECT id, user_id, draft_key, data, created_at, updated_at
      FROM #{table(:drafts)}
      WHERE id > $1 AND (draft_key LIKE 'new_topic%' OR draft_key LIKE 'topic_%')
      ORDER BY id
      LIMIT $2
    SQL
  end

  def unread_notifications_after(id, limit, types)
    query(<<~SQL, [id, limit, array(types)])
      SELECT id, notification_type, user_id, topic_id, post_number, created_at
      FROM #{table(:notifications)}
      WHERE id > $1 AND NOT "read" AND notification_type = ANY($3::int[])
        AND topic_id IS NOT NULL AND post_number IS NOT NULL
      ORDER BY id
      LIMIT $2
    SQL
  end

  # Check for the table, because older copies of Discourse's database were exported without notifications.
  def notifications? = table_exists?(:notifications)

  def category_users_after(id, limit)
    levels = [Forum::DiscourseImport::MUTED_LEVEL, Forum::DiscourseImport::WATCHING_LEVEL,
              Forum::DiscourseImport::WATCHING_FIRST_POST_LEVEL]
    query(<<~SQL, [id, limit, array(levels)])
      SELECT id, user_id, category_id, notification_level
      FROM #{table(:category_users)}
      WHERE id > $1 AND notification_level = ANY($3::int[])
      ORDER BY id
      LIMIT $2
    SQL
  end

  def tag_user_counts
    query(<<~SQL)
      SELECT t.name, tu.notification_level, COUNT(*) AS count
      FROM #{table(:tag_users)} tu
      JOIN #{table(:tags)} t ON t.id = tu.tag_id
      GROUP BY t.name, tu.notification_level
      ORDER BY t.name, tu.notification_level
    SQL
  end

  def exercism_user_ids(user_ids)
    query(<<~SQL, [array(user_ids)]).to_h { |row| [row[:user_id], row[:external_id]] }
      SELECT user_id, external_id FROM #{table(:single_sign_on_records)} WHERE user_id = ANY($1::int[])
    SQL
  end

  def user_ids_by_username(usernames)
    query(<<~SQL, [array(usernames.map(&:downcase).uniq)]).to_h { |row| [row[:username_lower], row[:id]] }
      SELECT id, username_lower FROM #{table(:users)} WHERE username_lower = ANY($1::text[])
    SQL
  end

  def upload(digest)
    query(<<~SQL, [digest]).first
      SELECT id, user_id, sha1, original_filename, extension, url
      FROM #{table(:uploads)}
      WHERE sha1 = $1
      LIMIT 1
    SQL
  end

  def non_image_upload_counts(image_extensions)
    query(<<~SQL, [array(image_extensions)]).to_h { |row| [row[:extension], row[:count]] }
      SELECT LOWER(COALESCE(extension, '')) AS extension, COUNT(*) AS count
      FROM #{table(:uploads)}
      WHERE LOWER(COALESCE(extension, '')) <> ALL($1::text[])
      GROUP BY 1
      ORDER BY 1
    SQL
  end

  private
  attr_reader :connection

  def query(sql, params = [])
    result = connection.exec_params(sql, params)
    result.map_types!(@types)
    result.map(&:symbolize_keys)
  end

  def table(name) = "#{@schema}.#{connection.quote_ident(name.to_s)}"

  def array(values) = PG::TextEncoder::Array.new.encode(values)

  def answers_sql = @answers_sql ||= answers_query

  def answers_query
    if table_exists?(:discourse_solved_topic_answers)
      # Order the answers oldest first, so the newest of a topic's answers is read last and wins.
      <<~SQL
        SELECT st.topic_id, a.answer_post_id AS post_id, a.updated_at
        FROM #{table(:discourse_solved_topic_answers)} a
        JOIN #{table(:discourse_solved_solved_topics)} st ON st.id = a.solved_topic_id
        WHERE st.topic_id = ANY($1::int[])
        ORDER BY a.created_at
      SQL
    elsif table_exists?(:discourse_solved_solved_topics)
      <<~SQL
        SELECT topic_id, answer_post_id AS post_id, updated_at
        FROM #{table(:discourse_solved_solved_topics)}
        WHERE topic_id = ANY($1::int[]) AND answer_post_id IS NOT NULL
      SQL
    else
      <<~SQL
        SELECT topic_id, value::int AS post_id, updated_at
        FROM #{table(:topic_custom_fields)}
        WHERE topic_id = ANY($1::int[]) AND name = 'accepted_answer_post_id' AND value ~ '^[0-9]+$'
      SQL
    end
  end

  def table_exists?(name)
    query("SELECT to_regclass($1) IS NOT NULL AS present", ["#{@schema}.#{name}"]).first[:present]
  end

  TIMESTAMP_OID = 1114
  private_constant :TIMESTAMP_OID
end
