# Builds a small copy of Discourse's database for the Discourse import's
# tests. The tables (test/fixtures/files/discourse_import/schema.sql) go in a
# schema of their own inside the test's transaction, so they disappear with
# it, and the import reads them through the test's own connection.
module DiscourseImportHelpers
  DISCOURSE_SCHEMA = "discourse_fixture".freeze
  DISCOURSE_UPLOADS = Rails.root.join("test", "fixtures", "files", "discourse_import", "uploads").to_s
  # A small topic map for the tests, so that the real one's ids don't decide
  # where the tests' topics go.
  DISCOURSE_TOPIC_MAP = Rails.root.join("test", "fixtures", "files", "discourse_import", "topic_map.jsonl").to_s
  # The SHA1 of the PNG in DISCOURSE_UPLOADS, and the short URL that Discourse
  # writes for it in posts.
  DISCOURSE_UPLOAD_SHA1 = "1a5c2c3e00303011b167173c834a46f6f60926f2".freeze
  DISCOURSE_UPLOAD_SHORT_URL = "upload://3LbToXwqxlqS5mpSGnox9Sut0Fc.png".freeze

  def create_discourse_schema!
    sql = Rails.root.join("test", "fixtures", "files", "discourse_import", "schema.sql").read
    connection = ActiveRecord::Base.connection
    connection.execute("CREATE SCHEMA #{DISCOURSE_SCHEMA}")
    connection.execute(sql.gsub("CREATE TABLE ", "CREATE TABLE #{DISCOURSE_SCHEMA}."))
  end

  def discourse_source
    Forum::DiscourseImport::Source.new(ActiveRecord::Base.connection.raw_connection, schema: DISCOURSE_SCHEMA)
  end

  def insert_discourse!(table, **values)
    values = DISCOURSE_DEFAULTS.fetch(table, {}).transform_values { |value| value.respond_to?(:call) ? value.() : value }.merge(values)
    connection = ActiveRecord::Base.connection
    columns = values.keys.map { |column| connection.quote_column_name(column) }.join(", ")
    quoted = values.values.map { |value| connection.quote(value.is_a?(Time) ? value.utc.to_fs(:db) : value) }.join(", ")
    connection.execute("INSERT INTO #{DISCOURSE_SCHEMA}.#{table} (#{columns}) VALUES (#{quoted})")
  end

  # Discourse users who signed in with Exercism have the Exercism user's id
  # as their external id.
  def link_discourse_user!(discourse_user_id, user)
    insert_discourse!(:single_sign_on_records, user_id: discourse_user_id, external_id: user.id.to_s)
  end

  # A topic with its opening post, which has the id <topic id>01.
  def insert_discourse_topic!(id:, user_id:, category_id: 10, title: "How do I loop in Ruby?", raw: "I am stuck on loops.", **topic)
    insert_discourse!(:topics, id:, title:, slug: title.parameterize, user_id:, category_id:, **topic)
    insert_discourse!(:posts, id: (id * 100) + 1, topic_id: id, post_number: 1, user_id:, raw:)
  end

  def insert_discourse_category!(id, slug, parent_category_id: nil)
    insert_discourse!(:categories, id:, name: slug.titleize, slug:, parent_category_id:)
  end

  DISCOURSE_DEFAULTS = {
    topics: { created_at: -> { 2.years.ago }, updated_at: -> { 2.years.ago } },
    posts: { created_at: -> { 2.years.ago }, updated_at: -> { 2.years.ago } },
    post_revisions: { created_at: -> { 1.year.ago }, updated_at: -> { 1.year.ago } },
    post_actions: { post_action_type_id: 2, created_at: -> { 1.year.ago }, updated_at: -> { 1.year.ago } },
    discourse_solved_solved_topics: { created_at: -> { 1.year.ago }, updated_at: -> { 1.year.ago } },
    discourse_solved_topic_answers: { created_at: -> { 1.year.ago }, updated_at: -> { 1.year.ago } },
    tag_users: { created_at: -> { 1.year.ago }, updated_at: -> { 1.year.ago } },
    notifications: { created_at: -> { 1.week.ago }, updated_at: -> { 1.week.ago } },
    drafts: { created_at: -> { 1.month.ago }, updated_at: -> { 1.month.ago } },
    polls: { created_at: -> { 1.year.ago }, updated_at: -> { 1.year.ago } },
    poll_options: { digest: -> { SecureRandom.hex(16) }, created_at: -> { 1.year.ago }, updated_at: -> { 1.year.ago } },
    poll_votes: { created_at: -> { 1.year.ago }, updated_at: -> { 1.year.ago } }
  }.freeze
end
