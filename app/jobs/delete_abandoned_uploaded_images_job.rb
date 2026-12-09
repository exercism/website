class DeleteAbandonedUploadedImagesJob < ApplicationJob
  queue_as :dribble

  def perform = UploadedImage::DeleteAbandoned.()
end
