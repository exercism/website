# The issues, pull requests and forum threads with activity that
# exercism-agent hasn't handled, the earliest first.
class Task::RetrievePendingItems
  include Mandate

  DEFAULT_PER_PAGE = 50
  MAX_PER_PAGE = 100
  MODELS = [Github::Issue, Github::PullRequest, Forum::Thread].freeze
  TASK_INCLUDES = [:waiting_on, :contributors, { task_items: :item }].freeze

  initialize_with page: 1, per_page: DEFAULT_PER_PAGE

  def call
    Kaminari.paginate_array(records, total_count:).page(page).per(per_page)
  end

  private
  def records
    rows = ActiveRecord::Base.connection.select_rows(<<~SQL.squish)
      #{pending_sql}
      ORDER BY agent_pending_since, item_type, id
      LIMIT #{per_page.to_i} OFFSET #{(page.to_i - 1) * per_page.to_i}
    SQL
    by_type = rows.group_by(&:first).to_h do |type, type_rows|
      [type, type.constantize.includes(task: TASK_INCLUDES).where(id: type_rows.map(&:second)).index_by(&:id)]
    end

    rows.map { |type, id| by_type[type][id.to_i] }.compact
  end

  def total_count = ActiveRecord::Base.connection.select_value("SELECT COUNT(*) FROM (#{pending_sql}) pending").to_i

  def pending_sql
    MODELS.map do |model|
      "SELECT '#{model.name}' AS item_type, id, agent_pending_since FROM #{model.table_name} WHERE agent_pending_since IS NOT NULL"
    end.join(" UNION ALL ")
  end
end
