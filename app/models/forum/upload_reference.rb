# Records that a post or a draft shows an upload (see Forum::Upload::UpdateReferences).
# An upload that nothing shows for a day is deleted (see Forum::Upload::DeleteAbandoned).
class Forum::UploadReference < ApplicationRecord
  belongs_to :upload, class_name: "Forum::Upload"
  belongs_to :post, class_name: "Forum::Post", optional: true
  belongs_to :draft, class_name: "Forum::Draft", optional: true

  # The upload's day of grace starts again each time it loses a reference.
  after_destroy { Forum::Upload.where(id: upload_id).update_all(unreferenced_at: Time.current) }
end
