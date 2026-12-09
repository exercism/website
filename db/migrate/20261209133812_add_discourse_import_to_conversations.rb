class AddDiscourseImportToConversations < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # The Discourse import (Conversation::DiscourseImport::Run) finds the
    # messages it imported before by their Discourse post's id, so that it
    # can run again.
    add_column :conversation_messages, :discourse_post_id, :bigint
    add_index :conversation_messages, :discourse_post_id, unique: true
  end
end
