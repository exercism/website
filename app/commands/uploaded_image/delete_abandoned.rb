# Deletes each uploaded image, with its file, once nothing has shown it for a
# day (UploadedImage::ABANDONED_AFTER). That covers images uploaded to a
# composer and never used, and images taken out of a draft.
# DeleteAbandonedUploadedImagesJob runs it every night.
#
# A reference has no foreign key to its referencer, so a referencer deleted
# without its callbacks (with delete_all, say) leaves its references behind.
# Those are destroyed first, which starts their images' day of grace.
class UploadedImage::DeleteAbandoned
  include Mandate

  def call
    destroy_orphaned_references!
    delete_abandoned_images!
  end

  private
  def destroy_orphaned_references!
    UploadedImage::Reference.distinct.pluck(:referencer_type).each do |type|
      UploadedImage::Reference.where(referencer_type: type).
        where.not(referencer_id: type.constantize.select(:id)).
        find_each(&:destroy)
    end
  end

  def delete_abandoned_images!
    UploadedImage.abandoned.find_each do |image|
      # The lock waits for any save that is adding a reference to the image
      # right now, and the check runs again after it.
      image.with_lock do
        image.destroy if UploadedImage.abandoned.exists?(image.id)
      end
    end
  end
end
