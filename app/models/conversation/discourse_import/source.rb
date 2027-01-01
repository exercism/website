class Conversation::DiscourseImport::Source
  def initialize(connection, schema: "public")
    @connection = connection
    @schema = connection.quote_ident(schema)
    @types = PG::BasicTypeMapForResults.new(connection).tap do |map|
      # Read Discourse's timestamps as UTC, because it stores UTC times without a time zone.
      map.add_coder(PG::TextDecoder::TimestampUtc.new(name: "timestamp", oid: TIMESTAMP_OID))
    end
  end

  def private_message_topics
    query(<<~SQL, [Conversation::DiscourseImport::DISCOBOT_USERNAME])
      WITH people AS (
        SELECT topic_id, user_id FROM #{table(:topic_allowed_users)}
        UNION
        SELECT tag.topic_id, gu.user_id
        FROM #{table(:topic_allowed_groups)} tag
        JOIN #{table(:group_users)} gu ON gu.group_id = tag.group_id
      )
      SELECT t.id,
             ARRAY_AGG(people.user_id ORDER BY people.user_id) AS user_ids,
             BOOL_OR(u.username_lower = $1) OR EXISTS (
               SELECT 1 FROM #{table(:posts)} p JOIN #{table(:users)} pu ON pu.id = p.user_id
               WHERE p.topic_id = t.id AND pu.username_lower = $1
             ) AS with_discobot,
             EXISTS (SELECT 1 FROM #{table(:topic_allowed_groups)} tag WHERE tag.topic_id = t.id) AS sent_to_group
      FROM #{table(:topics)} t
      JOIN people ON people.topic_id = t.id
      LEFT JOIN #{table(:users)} u ON u.id = people.user_id
      WHERE t.archetype = 'private_message' AND t.subtype = 'user_to_user' AND t.deleted_at IS NULL
      GROUP BY t.id
      ORDER BY t.id
    SQL
  end

  def posts(topic_ids)
    query(<<~SQL, [array(topic_ids), Conversation::DiscourseImport::REGULAR_POST_TYPE])
      SELECT id, topic_id, user_id, raw, created_at, updated_at
      FROM #{table(:posts)}
      WHERE topic_id = ANY($1::int[]) AND post_type = $2 AND deleted_at IS NULL
      ORDER BY created_at, id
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
      SELECT id, sha1, original_filename, extension, url
      FROM #{table(:uploads)}
      WHERE sha1 = $1
      LIMIT 1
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

  TIMESTAMP_OID = 1114
  private_constant :TIMESTAMP_OID
end
