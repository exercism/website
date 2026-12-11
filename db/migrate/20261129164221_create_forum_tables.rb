class CreateForumTables < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    create_table :forum_categories do |t|
      t.references :parent, null: true, foreign_key: { to_table: :forum_categories }
      t.string :slug, null: false
      t.string :name, null: false
      t.text :description
      t.integer :position, null: false, default: 0
      t.boolean :staff_only, null: false, default: false
      t.integer :threads_count, null: false, default: 0

      t.timestamps

      t.index %i[parent_id slug], unique: true
    end

    create_table :forum_threads do |t|
      t.references :category, null: false, foreign_key: { to_table: :forum_categories }
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.string :slug, null: false
      t.integer :posts_count, null: false, default: 0
      t.integer :likes_count, null: false, default: 0
      t.integer :views_count, null: false, default: 0
      t.datetime :last_posted_at, null: false
      t.references :last_post_user, null: true, foreign_key: { to_table: :users }
      t.bigint :solution_post_id, null: true
      t.datetime :pinned_at
      t.datetime :closed_at

      # Postgres keeps this up to date from the title, for the forum's search
      # (see Forum::Thread::Search).
      t.virtual :search_vector, type: :tsvector, as: "to_tsvector('english', title)", stored: true

      t.timestamps

      t.index :last_posted_at
      t.index %i[category_id last_posted_at]
      t.index %i[likes_count posts_count]
      t.index :search_vector, using: :gin
    end

    create_table :forum_posts do |t|
      t.references :thread, null: false, foreign_key: { to_table: :forum_threads }
      t.references :user, null: false, foreign_key: true
      t.integer :number, null: false
      t.bigint :reply_to_post_id, null: true
      t.text :content_markdown, null: false
      t.text :content_html, null: false
      t.integer :likes_count, null: false, default: 0
      t.datetime :edited_at
      t.integer :revisions_count, null: false, default: 0

      # Postgres keeps this up to date from the markdown, for the forum's search
      # (see Forum::Thread::Search).
      t.virtual :search_vector, type: :tsvector, as: "to_tsvector('english', content_markdown)", stored: true

      t.timestamps

      t.index %i[thread_id number], unique: true
      t.index :search_vector, using: :gin
    end
    add_foreign_key :forum_posts, :forum_posts, column: :reply_to_post_id
    add_foreign_key :forum_threads, :forum_posts, column: :solution_post_id

    create_table :forum_post_revisions do |t|
      t.references :post, null: false, foreign_key: { to_table: :forum_posts }
      t.references :user, null: false, foreign_key: true
      t.integer :number, null: false
      t.text :content_markdown, null: false

      t.timestamps

      t.index %i[post_id number], unique: true
    end

    create_table :forum_tags do |t|
      t.string :name, null: false
      t.integer :threads_count, null: false, default: 0

      t.timestamps

      t.index :name, unique: true
    end

    create_table :forum_thread_tags do |t|
      t.references :thread, null: false, foreign_key: { to_table: :forum_threads }, index: false
      t.references :tag, null: false, foreign_key: { to_table: :forum_tags }

      t.timestamps

      t.index %i[thread_id tag_id], unique: true
    end

    create_table :forum_likes do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.references :post, null: false, foreign_key: { to_table: :forum_posts }

      t.timestamps

      t.index %i[user_id post_id], unique: true
    end

    create_table :forum_drafts do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :key, null: false
      t.string :title
      t.references :category, null: true, foreign_key: { to_table: :forum_categories, on_delete: :nullify }
      t.json :tag_names
      t.text :content_markdown

      t.timestamps

      t.index %i[user_id key], unique: true
    end

    create_table :forum_thread_readings do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.references :thread, null: false, foreign_key: { to_table: :forum_threads }
      t.integer :last_read_post_number, null: false, default: 0

      t.timestamps

      t.index %i[user_id thread_id], unique: true
    end

    create_table :forum_uploads do |t|
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
  end
end
