class AddUnreferencedAtAndOriginToForumUploads < ActiveRecord::Migration[7.2]
  def change
    return if Rails.env.production?

    # When the upload was created, or last stopped being shown by a post or a
    # draft. Forum::Upload::DeleteAbandoned counts the 24 hours from here.
    add_column :forum_uploads, :unreferenced_at, :datetime, null: false, default: -> { "CURRENT_TIMESTAMP" }
    # The address of the image on another site that Forum::Post::CopyRemoteImages copied.
    add_column :forum_uploads, :origin, :text
  end
end
