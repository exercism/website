class CreateForumUploadReferences < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # Each row says that a post or a draft shows an upload. Deleting the upload,
    # the post or the draft deletes its rows.
    create_table :forum_upload_references do |t|
      t.references :upload, null: false, foreign_key: { to_table: :forum_uploads, on_delete: :cascade }
      t.references :post, null: true, index: false, foreign_key: { to_table: :forum_posts, on_delete: :cascade }
      t.references :draft, null: true, index: false, foreign_key: { to_table: :forum_drafts, on_delete: :cascade }

      t.timestamps

      t.index %i[post_id upload_id], unique: true
      t.index %i[draft_id upload_id], unique: true
      t.check_constraint "num_nonnulls(post_id, draft_id) = 1", name: "forum_upload_references_one_target"
    end
  end
end
