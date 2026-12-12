# Forum search matches the start of the word someone is still typing (see
# Forum::Thread::BuildPartialWordCondition). It needs the words unstemmed, so
# these indexes hold them with the "simple" configuration. ANALYZE collects the
# statistics that Postgres uses to choose them. Create them on production by
# hand, before the code that uses them is deployed:
#
#   CREATE INDEX CONCURRENTLY index_forum_threads_on_simple_title
#     ON forum_threads USING gin (to_tsvector('simple', title));
#   CREATE INDEX CONCURRENTLY index_forum_posts_on_simple_content_markdown
#     ON forum_posts USING gin (to_tsvector('simple', content_markdown));
#   ANALYZE forum_threads;
#   ANALYZE forum_posts;
class AddPartialWordIndexesToForum < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_index :forum_threads, "to_tsvector('simple', title)", using: :gin,
      name: "index_forum_threads_on_simple_title", algorithm: :concurrently, if_not_exists: true
    add_index :forum_posts, "to_tsvector('simple', content_markdown)", using: :gin,
      name: "index_forum_posts_on_simple_content_markdown", algorithm: :concurrently, if_not_exists: true
  end

  def down
    return if Rails.env.production?

    remove_index :forum_posts, name: "index_forum_posts_on_simple_content_markdown", algorithm: :concurrently, if_exists: true
    remove_index :forum_threads, name: "index_forum_threads_on_simple_title", algorithm: :concurrently, if_exists: true
  end
end
