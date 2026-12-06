# Tells every moderator who has a moderation page open that something on it changed, so the page loads its data again.
# The commands that change what those pages show call this.
# The message goes out once the change is committed, so a page never loads the data from before it.
class Moderation::NotifyModerators
  include Mandate

  def call
    ActiveRecord.after_all_transactions_commit { ModeratorsChannel.broadcast_changed! }
  end
end
