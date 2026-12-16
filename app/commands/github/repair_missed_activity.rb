# The weekly resyncs compare GitHub's last update of an issue or pull request
# with the last activity the website received, so a missed webhook still marks
# the item as needing exercism-agent.
class Github::RepairMissedActivity
  include Mandate

  initialize_with :item, :github_updated_at, missed_opening: false

  def call
    return if github_updated_at.blank?

    start_tracking!
    record_missed_activity!
  end

  private
  # Items from before activity was tracked start from GitHub's time, without
  # being marked.
  def start_tracking!
    return if item.last_activity_at || missed_opening

    item.update_columns(last_activity_at: github_updated_at)
  end

  def record_missed_activity!
    return unless missed_opening || missed_activity?

    item.record_activity!(github_updated_at)
  end

  def missed_activity? = github_updated_at > item.last_activity_at
end
