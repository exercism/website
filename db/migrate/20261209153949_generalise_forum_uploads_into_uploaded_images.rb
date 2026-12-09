class GeneraliseForumUploadsIntoUploadedImages < ActiveRecord::Migration[7.2]
  def up
    return if Rails.env.production?

    rename_table :forum_uploads, :uploaded_images
    execute "UPDATE active_storage_attachments SET record_type = 'UploadedImage' WHERE record_type = 'Forum::Upload'"

    # Each row says that a record, such as a forum post or draft, shows an
    # image. Deleting the image deletes its rows. A referencer can't have a
    # foreign key, so UsesUploadedImages destroys its rows.
    create_table :uploaded_image_references do |t|
      t.references :uploaded_image, null: false, foreign_key: { on_delete: :cascade }
      t.references :referencer, polymorphic: true, null: false, index: false

      t.timestamps

      t.index %i[referencer_type referencer_id uploaded_image_id], unique: true,
        name: "index_uploaded_image_references_on_referencer_and_image"
    end

    execute <<~SQL
      INSERT INTO uploaded_image_references (uploaded_image_id, referencer_type, referencer_id, created_at, updated_at)
      SELECT upload_id, CASE WHEN post_id IS NULL THEN 'Forum::Draft' ELSE 'Forum::Post' END,
             COALESCE(post_id, draft_id), created_at, updated_at
      FROM forum_upload_references
    SQL
    drop_table :forum_upload_references
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
