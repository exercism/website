class AddDiscourseImportToConversations < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # The Discourse import (Conversation::DiscourseImport::Run) finds the
    # messages it imported before by their Discourse post's id, so that it
    # can run again.
    add_column :conversation_messages, :discourse_post_id, :bigint
    add_index :conversation_messages, :discourse_post_id, unique: true

    # The images in imported messages. Each conversation has its own copy,
    # so that deleting a conversation deletes its images.
    create_table :conversation_uploads do |t|
      t.references :conversation, null: false, foreign_key: true, index: false
      t.bigint :discourse_id, null: false

      t.timestamps

      t.index %i[conversation_id discourse_id], unique: true
    end
  end
end
