# An issue, pull request or forum thread, as exercism-agent reads it. The times
# keep their microseconds, because the agent sends last_activity_at back to
# mark the item handled.
class Task::SerializeItem
  include Mandate

  initialize_with :item, with_task: true

  def call
    {
      type: TaskItem.type_for(item),
      id: item.id,
      title: item.title,
      url:,
      **details,
      last_activity_at: item.last_activity_at&.iso8601(6),
      agent_pending_since: item.agent_pending_since&.iso8601(6),
      **task
    }
  end

  private
  def details
    case item
    when Forum::Thread
      { category: item.category.key, is_visible: item.visible }
    else
      { repo: item.repo, number: item.number, state: state.to_s, is_private: item.private_repo }
    end
  end

  def url
    case item
    when Forum::Thread then Exercism::Routes.forum_thread_url(item.slug, item)
    else item.github_url
    end
  end

  def state = item.is_a?(Github::Issue) ? item.status : item.state

  def task
    return {} unless with_task

    { task: item.task ? Task::Serialize.(item.task) : nil }
  end
end
