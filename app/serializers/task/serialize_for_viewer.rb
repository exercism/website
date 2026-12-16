# Tasks as the Tasks page shows them to the viewer, with only the items the
# viewer could open themselves (see TaskItem.visible_to). A task is outdated
# while one of those items has activity that exercism-agent hasn't handled,
# and pending_since is the earliest of that activity.
class Task::SerializeForViewer
  include Mandate

  initialize_with :tasks, :user

  def call
    tasks.map do |task|
      items = items_by_task_id.fetch(task.id, [])
      {
        uuid: task.uuid,
        title: task.title,
        items: items.map { |item| serialize_item(item) },
        waiting_on: people(task, :waiting_on),
        contributors: people(task, :contributor),
        pending_since: items.filter_map(&:agent_pending_since).min&.iso8601,
        latest_activity_at: items.filter_map(&:last_activity_at).max&.iso8601,
        viewer_state: user ? { is_watching: watched_task_ids.include?(task.id) } : nil
      }
    end
  end

  private
  def serialize_item(item)
    {
      type: TaskItem.type_for(item),
      title: item.title,
      url: item_url(item),
      **item_details(item),
      track: item_track(item)&.then { |track| Forum::SerializeTrack.(track) },
      is_pending: item.agent_pending_since.present?
    }
  end

  def item_details(item)
    case item
    when Forum::Thread then { category: item.category.name }
    when Github::Issue then { repo: item.repo, number: item.number, state: item.status.to_s }
    else { repo: item.repo, number: item.number, state: item.state.to_s }
    end
  end

  def item_url(item)
    item.is_a?(Forum::Thread) ? Exercism::Routes.forum_thread_url(item.slug, item) : item.github_url
  end

  def item_track(item)
    item.is_a?(Forum::Thread) ? item.track : tracks_by_slug[Track.slug_from_repo(item.repo)]
  end

  def people(task, role)
    people_by_task_id.fetch(task.id, []).
      select { |person| person.role.to_sym == role }.
      map { |person| { handle: person.user.handle, avatar_url: person.user.avatar_url } }
  end

  memoize
  def items_by_task_id
    links = TaskItem.visible_to(user).where(task_id: tasks.map(&:id)).includes(:item).order(:id).to_a
    threads = links.map(&:item).grep(Forum::Thread)
    ActiveRecord::Associations::Preloader.new(records: threads, associations: :track).()
    links.group_by(&:task_id).transform_values { |task_links| task_links.map(&:item) }
  end

  memoize
  def tracks_by_slug
    slugs = items_by_task_id.values.flatten.reject { |item| item.is_a?(Forum::Thread) }.
      map { |item| Track.slug_from_repo(item.repo) }.uniq
    Track.where(slug: slugs).index_by(&:slug)
  end

  memoize
  def people_by_task_id
    TaskPerson.where(task_id: tasks.map(&:id)).includes(:user).order(:id).group_by(&:task_id)
  end

  memoize
  def watched_task_ids = TaskWatch.watching.where(user:, task_id: tasks.map(&:id)).pluck(:task_id).to_set
end
