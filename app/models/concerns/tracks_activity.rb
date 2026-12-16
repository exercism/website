# GitHub issues, pull requests and forum threads record when something last
# happened on them, and the earliest activity that exercism-agent hasn't handled.
module TracksActivity
  extend ActiveSupport::Concern

  included do
    scope :agent_pending, -> { where.not(agent_pending_since: nil) }

    has_one :task_item, class_name: "TaskItem", as: :item, dependent: nil
    has_one :task, through: :task_item
  end

  # agent_pending_since never moves forward, so an older comment that arrives
  # late moves it back to that comment.
  def record_activity!(occurred_at = nil)
    received_at = Time.current
    occurred_at ||= received_at

    self.class.where(id:).update_all([
                                       "last_activity_at = ?, agent_pending_since = LEAST(COALESCE(agent_pending_since, ?), ?)",
                                       received_at, occurred_at, occurred_at
                                     ])
    reload
  end

  def agent_pending? = agent_pending_since.present?
end
