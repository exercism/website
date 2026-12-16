# A page of the tasks Task::Filter finds, with the latest activity on the
# items the user can see first.
class Task::Retrieve
  include Mandate

  PER_PAGE = 30

  initialize_with user: nil, page: 1, mine: nil, waiting_on: nil, person: nil, repo: nil, track: nil

  def call
    Task::Filter.(user:, mine:, waiting_on:, person:, repo:, track:).
      select("tasks.*", "(#{latest_activity_sql}) AS latest_activity_at").
      order(Arel.sql("latest_activity_at DESC NULLS LAST"), id: :desc).
      page(page).per(PER_PAGE)
  end

  private
  def latest_activity_sql
    <<~SQL.squish
      SELECT MAX(COALESCE(issues.last_activity_at, pull_requests.last_activity_at, threads.last_activity_at))
      FROM task_items
      LEFT JOIN github_issues issues ON task_items.item_type = 'Github::Issue' AND issues.id = task_items.item_id
      LEFT JOIN github_pull_requests pull_requests
        ON task_items.item_type = 'Github::PullRequest' AND pull_requests.id = task_items.item_id
      LEFT JOIN forum_threads threads ON task_items.item_type = 'Forum::Thread' AND threads.id = task_items.item_id
      WHERE task_items.task_id = tasks.id AND task_items.id IN (#{TaskItem.visible_to(user).select(:id).to_sql})
    SQL
  end
end
