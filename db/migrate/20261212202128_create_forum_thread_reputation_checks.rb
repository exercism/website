class CreateForumThreadReputationChecks < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    create_table :forum_thread_reputation_checks do |t|
      t.bigint :thread_id, null: false
      t.jsonb :answers, null: false

      t.datetime :created_at, null: false

      t.index :thread_id
    end
  end
end
