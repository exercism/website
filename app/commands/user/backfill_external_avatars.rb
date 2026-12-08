# Copies the external avatars of existing users into our own storage, one
# batch at a time, with a pause between batches. Each batch queues the next
# one, starting after the last user it handled.
#
# Start it from a console with User::BackfillExternalAvatars.defer. To resume
# after stopping it, pass the last user id from the log as after_id. To go
# faster or slower, pass a different batch_size.
#
# If a copy fails for a reason that may be temporary (a timeout or a 5xx),
# the user keeps their external avatar and the run moves on. Running it again
# from the start picks up only those users.
class User::BackfillExternalAvatars
  include Mandate

  queue_as :dribble

  BATCH_SIZE = 100
  PAUSE = 1.minute

  initialize_with after_id: 0, batch_size: BATCH_SIZE

  def call
    copy_avatars!
    queue_next_batch!
  end

  private
  def copy_avatars!
    users.each do |user|
      User::CopyExternalAvatar.(user, user.attributes['avatar_url'])
    rescue StandardError => e
      Rails.logger.warn("[BackfillExternalAvatars] user #{user.id} failed: #{e.class}: #{e.message}")
    end

    Rails.logger.info("[BackfillExternalAvatars] done up to user #{users.last&.id}")
  end

  def queue_next_batch!
    return if users.size < batch_size

    self.class.defer(after_id: users.last.id, batch_size:, wait: PAUSE)
  end

  memoize
  def users
    User.where.not(avatar_url: nil).
      where.missing(:avatar_attachment).
      where("users.id > ?", after_id).
      order(:id).
      limit(batch_size).
      to_a
  end
end
