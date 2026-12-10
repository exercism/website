# Builds a small copy of Discourse's database for the private messages
# import's tests. The tables
# (test/fixtures/files/conversation_discourse_import/schema.sql) go in a
# schema of their own inside the test's transaction, so they disappear with
# it, and the import reads them through the test's own connection.
module ConversationDiscourseImportHelpers
  DISCOURSE_SCHEMA = "discourse_messages_fixture".freeze
  DISCOURSE_UPLOADS = Rails.root.join("test", "fixtures", "files", "conversation_discourse_import", "uploads").to_s
  # The SHA1 of the PNG in DISCOURSE_UPLOADS, and the short URL that Discourse
  # writes for it in posts.
  DISCOURSE_UPLOAD_SHA1 = "1a5c2c3e00303011b167173c834a46f6f60926f2".freeze
  DISCOURSE_UPLOAD_SHORT_URL = "upload://3LbToXwqxlqS5mpSGnox9Sut0Fc.png".freeze

  def create_discourse_schema!
    sql = Rails.root.join("test", "fixtures", "files", "conversation_discourse_import", "schema.sql").read
    connection = ActiveRecord::Base.connection
    connection.execute("CREATE SCHEMA #{DISCOURSE_SCHEMA}")
    connection.execute(sql.gsub("CREATE TABLE ", "CREATE TABLE #{DISCOURSE_SCHEMA}."))
  end

  def discourse_source
    Conversation::DiscourseImport::Source.new(ActiveRecord::Base.connection.raw_connection, schema: DISCOURSE_SCHEMA)
  end

  def insert_discourse!(table, **values)
    defaults = { created_at: 2.years.ago, updated_at: 2.years.ago }
    values = defaults.slice(*TIMESTAMPED.fetch(table, [])).merge(values)
    connection = ActiveRecord::Base.connection
    columns = values.keys.map { |column| connection.quote_column_name(column) }.join(", ")
    quoted = values.values.map { |value| connection.quote(value.is_a?(Time) ? value.utc.to_fs(:db) : value) }.join(", ")
    connection.execute("INSERT INTO #{DISCOURSE_SCHEMA}.#{table} (#{columns}) VALUES (#{quoted})")
  end

  # A Discourse user, linked to the Exercism user if one is given, as when
  # they signed in with Exercism.
  def insert_discourse_user!(id, username, exercism_user = nil)
    insert_discourse!(:users, id:, username:, username_lower: username.downcase)
    insert_discourse!(:single_sign_on_records, user_id: id, external_id: exercism_user.id.to_s) if exercism_user
  end

  # A private message topic between these Discourse users, with its first
  # post, which has the id <topic id>01.
  def insert_discourse_message_topic!(id:, user_ids:, raw: "Hello", created_at: 2.years.ago, **topic)
    insert_discourse!(:topics, id:, title: "Topic #{id}", user_id: user_ids.first, archetype: "private_message",
      subtype: "user_to_user", created_at:, updated_at: created_at, **topic)
    user_ids.each { |user_id| insert_discourse!(:topic_allowed_users, user_id:, topic_id: id) }
    insert_discourse_post!(id: (id * 100) + 1, topic_id: id, user_id: user_ids.first, raw:, created_at:)
  end

  def insert_discourse_post!(id:, topic_id:, user_id:, raw:, created_at:, **post)
    insert_discourse!(:posts, id:, topic_id:, post_number: id % 100, user_id:, raw:, created_at:, updated_at: created_at,
      **post)
  end

  # Discourse finds uploads by their SHA1 digest.
  def insert_discourse_upload!(id:, filename:, digest:, extension:)
    insert_discourse!(:uploads, id:, user_id: 1, original_filename: filename, extension:,
      url: "/uploads/default/original/1X/#{digest}.#{extension}", **{ "sha1" => digest }.symbolize_keys)
  end

  TIMESTAMPED = {
    topics: %i[created_at updated_at],
    topic_allowed_users: %i[created_at updated_at],
    posts: %i[created_at updated_at],
    group_users: %i[created_at updated_at]
  }.freeze
end
