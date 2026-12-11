# Reads a copy of Discourse's Postgres database for the import. Discourse's
# models on GitHub (discourse/discourse, app/models) document the tables.
# Every method takes ids in batches and returns hashes with symbol keys, with
# integers, booleans and UTC times already converted.
class Forum::DiscourseImport::Source
  def initialize(connection, schema: "public")
    @connection = connection
    @schema = connection.quote_ident(schema)
    @types = PG::BasicTypeMapForResults.new(connection).tap do |map|
      # Discourse stores UTC times without a time zone. Read them as UTC, not
      # as the machine's local time.
      map.add_coder(PG::TextDecoder::TimestampUtc.new(name: "timestamp", oid: TIMESTAMP_OID))
    end
  end

  # Every category, with its path ("parent/child"), the id of the topic that
  # describes it, which isn't imported, and whether only some people could
  # read it (read_restricted), on its own or through its parent.
  def categories
    query(<<~SQL)
      SELECT c.id, c.topic_id,
             CASE WHEN p.id IS NULL THEN c.slug ELSE p.slug || '/' || c.slug END AS path,
             c.read_restricted OR COALESCE(p.read_restricted, FALSE) AS read_restricted
      FROM #{table(:categories)} c
      LEFT JOIN #{table(:categories)} p ON p.id = c.parent_category_id
    SQL
  end

  # The ids of the next topics to import, in order. Private messages are
  # included only when asked for. Category descriptions are never included.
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

  # The topics, each with the time of the latest change to it, its posts,
  # their likes or their polls' votes, so that a later run can skip the topics
  # that haven't changed.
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

  # Every post, of every type, in post number order. The importer picks the
  # ones it keeps, and reads when a topic was closed from the small actions.
  def posts(topic_ids)
    query(<<~SQL, [array(topic_ids)])
      SELECT id, topic_id, post_number, user_id, raw, post_type, action_code, reply_to_post_number,
             hidden, hidden_at, user_deleted, deleted_at, created_at, updated_at
      FROM #{table(:posts)}
      WHERE topic_id = ANY($1::int[])
      ORDER BY topic_id, post_number
    SQL
  end

  # Each edit of a post, oldest first, with whether staff hid it. A
  # revision's modifications are YAML, such as {"raw" => [before, after]}.
  def revisions(post_ids)
    query(<<~SQL, [array(post_ids)])
      SELECT post_id, number, user_id, modifications, hidden, created_at
      FROM #{table(:post_revisions)}
      WHERE post_id = ANY($1::int[])
      ORDER BY post_id, number
    SQL
  end

  # Whether everyone could see posts' edit history, from Discourse's
  # edit_history_visible_to_public setting. A setting left at its default
  # (true) has no row.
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

  # The polls in these posts, from Discourse's poll plugin, as
  # { post id => [{ name:, results:, voters:, options: [{ html:, votes: }] }] }.
  # Votes include the ones a poll was imported with (anonymous_votes), and
  # voters counts each person once.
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

  # The accepted answer of each topic, from the discourse-solved plugin, as
  # { topic id => { post_id:, updated_at: } }. The plugin has kept its
  # answers in three places over the years, so this reads whichever this
  # copy of the database has, newest first.
  def answers(topic_ids)
    rows = query(answers_sql, [array(topic_ids)])
    rows.each_with_object({}) { |row, answers| answers[row[:topic_id]] = row.slice(:post_id, :updated_at) }
  end

  # The next rows of topic_users after this id, in id order: how far each
  # user has read each topic, and their notification level for it. It reads
  # only the rows with a reading, a watch, tracking or a mute.
  def topic_users_after(id, limit)
    levels = [Forum::DiscourseImport::MUTED_LEVEL, Forum::DiscourseImport::TRACKING_LEVEL,
              Forum::DiscourseImport::WATCHING_LEVEL]
    query(<<~SQL, [id, limit, array(levels)])
      SELECT id, user_id, topic_id, last_read_post_number, notification_level, first_visited_at,
             COALESCE(notifications_changed_at, last_visited_at, first_visited_at) AS notification_changed_at,
             last_visited_at
      FROM #{table(:topic_users)}
      WHERE id > $1 AND (last_read_post_number > 0 OR notification_level = ANY($3::int[]))
      ORDER BY id
      LIMIT $2
    SQL
  end

  # The next drafts after this id, in id order, for new topics and replies.
  # A draft's data is JSON, with the text in "reply".
  def drafts_after(id, limit)
    query(<<~SQL, [id, limit])
      SELECT id, user_id, draft_key, data, created_at, updated_at
      FROM #{table(:drafts)}
      WHERE id > $1 AND (draft_key LIKE 'new_topic%' OR draft_key LIKE 'topic_%')
      ORDER BY id
      LIMIT $2
    SQL
  end

  # The next unread notifications after this id, in id order, of the given
  # types, about a post in a topic.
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

  # Older copies of Discourse's database were exported without notifications.
  def notifications? = table_exists?(:notifications)

  # The next rows of category_users after this id, in id order, with a
  # watch, a "watching first post" or a mute.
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

  # How many people watch or mute each tag, as rows of name,
  # notification_level and count.
  def tag_user_counts
    query(<<~SQL)
      SELECT t.name, tu.notification_level, COUNT(*) AS count
      FROM #{table(:tag_users)} tu
      JOIN #{table(:tags)} t ON t.id = tu.tag_id
      GROUP BY t.name, tu.notification_level
      ORDER BY t.name, tu.notification_level
    SQL
  end

  # Discourse user id => the Exercism user id that Discourse got when the
  # user signed in with Exercism (DiscourseController sends it as the
  # external_id).
  def exercism_user_ids(user_ids)
    query(<<~SQL, [array(user_ids)]).to_h { |row| [row[:user_id], row[:external_id]] }
      SELECT user_id, external_id FROM #{table(:single_sign_on_records)} WHERE user_id = ANY($1::int[])
    SQL
  end

  # Lowercased Discourse username => Discourse user id, for the usernames that
  # exist. Discourse usernames are unique whatever their case.
  def user_ids_by_username(usernames)
    query(<<~SQL, [array(usernames.map(&:downcase).uniq)]).to_h { |row| [row[:username_lower], row[:id]] }
      SELECT id, username_lower FROM #{table(:users)} WHERE username_lower = ANY($1::text[])
    SQL
  end

  # The upload with this SHA1.
  def upload(digest)
    query(<<~SQL, [digest]).first
      SELECT id, user_id, sha1, original_filename, extension, url
      FROM #{table(:uploads)}
      WHERE sha1 = $1
      LIMIT 1
    SQL
  end

  # How many uploads have each extension that isn't one of these, such as
  # { "pdf" => 2 }. The old forum only allowed images, so this should be
  # empty, and the report shows it if it isn't.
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

  # Works out which table holds the answers once, on the first batch.
  def answers_sql = @answers_sql ||= answers_query

  def answers_query
    if table_exists?(:discourse_solved_topic_answers)
      # A topic can have several answers here. The ORDER BY makes the newest win.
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
