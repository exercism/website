# exercism-agent sends back the last_activity_at it read. If nothing has
# arrived since, the item is no longer pending. If something newer has
# arrived, the item stays pending from where it was, so the next run reads
# from there again. Returns whether the item was cleared.
class Task::MarkItemHandled
  include Mandate

  initialize_with :item, :last_activity_at

  def call
    cleared = item.class.where(id: item.id, last_activity_at:).update_all(agent_pending_since: nil).positive?
    item.reload
    cleared
  end
end
