class CreateConversations < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # A private conversation between a fixed set of people. participants_key
    # holds the people's user ids, sorted and joined with commas, so that
    # there is one conversation per set of people.
    create_table :conversations do |t|
      t.string :participants_key, null: false
      t.datetime :last_message_at

      t.timestamps

      t.index :participants_key, unique: true
      t.index :last_message_at
    end

    create_table :conversation_participants do |t|
      t.references :conversation, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true
      t.bigint :last_read_message_id, null: false, default: 0
      t.boolean :muted, null: false, default: false

      t.timestamps

      t.index %i[conversation_id user_id], unique: true
    end

    create_table :conversation_messages do |t|
      t.references :conversation, null: false, foreign_key: true, index: false
      t.references :user, null: false, foreign_key: true
      t.text :content_markdown, null: false
      t.text :content_html, null: false
      t.datetime :edited_at

      t.timestamps

      t.index %i[conversation_id id]
    end

    add_column :user_communication_preferences, :email_on_conversation_message_notification, :boolean,
      null: false, default: true
  end
end
