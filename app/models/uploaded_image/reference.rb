# Records that a record, such as a forum post or draft, shows an uploaded image
# (see UsesUploadedImages). An image that nothing shows for a day is deleted
# (see UploadedImage::DeleteAbandoned).
class UploadedImage::Reference < ApplicationRecord
  belongs_to :uploaded_image
  belongs_to :referencer, polymorphic: true

  # The image's day of grace starts again each time it loses a reference.
  after_destroy { UploadedImage.where(id: uploaded_image_id).update_all(unreferenced_at: Time.current) }
end
