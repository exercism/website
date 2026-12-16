# GitHub issues, pull requests and forum threads record when something last
# happened on them, and the earliest activity that exercism-agent hasn't handled.
module TracksActivity
  extend ActiveSupport::Concern

  included do
    scope :agent_pending, -> { where.not(agent_pending_since: nil) }

    has_one :task_item, class_name: "TaskItem", as: :item, dependent: nil
    has_one :task, through: :task_item
  end

  class_methods do
    # Records activity on every item in the scope, such as
    # Github::Issue.where(id:).record_activity!. agent_pending_since never
    # moves forward, so an older comment that arrives late moves it back.
    def record_activity!(occurred_at = nil)
      received_at = Time.current
      occurred_at ||= received_at

      update_all([
                   "last_activity_at = ?, agent_pending_since = LEAST(COALESCE(agent_pending_since, ?), ?)",
                   received_at, occurred_at, occurred_at
                 ])
    end
  end

  def record_activity!(occurred_at = nil)
    self.class.where(id:).record_activity!(occurred_at)
    reload
  end

  def agent_pending? = agent_pending_since.present?
end
