# Tells the moderation pages that something changed. The message carries no data,
# so each page loads its own data again through its controller.
class ModeratorsChannel < ApplicationCable::Channel
  STREAM = "moderators".freeze

  def self.broadcast_changed!
    ActionCable.server.broadcast(STREAM, { type: "moderation.changed" })
  end

  def subscribed
    return reject unless current_user&.moderator?

    stream_from STREAM
  end

  def unsubscribed; end
end
