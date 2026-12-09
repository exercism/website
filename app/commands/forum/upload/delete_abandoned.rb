# Deletes each upload, with its file, once no post or draft has shown it for a
# day (Forum::Upload::ABANDONED_AFTER). That covers images uploaded to a
# composer and never posted, and images taken out of a draft. DeleteAbandonedForumUploadsJob
# runs it every night.
class Forum::Upload::DeleteAbandoned
  include Mandate

  def call
    Forum::Upload.abandoned.find_each do |upload|
      # The lock waits for any save that is adding a reference to the upload
      # right now, and the check runs again after it.
      upload.with_lock do
        upload.destroy if Forum::Upload.abandoned.exists?(upload.id)
      end
    end
  end
end
