# The tasks the user can see that match the page's filters. A task is visible
# if the user can open at least one of its items (see TaskItem.visible_to).
#
# mine is :waiting_on, :contributed or :watching, for the user's own lists.
# waiting_on and person are users: the tasks waiting on them, and the tasks
# waiting on them or that they contributed to. repo is a repo's full name,
# such as "exercism/ruby", and track is a Track.
class Task::Filter
  include Mandate

  MINE = %i[waiting_on contributed watching].freeze

  initialize_with user: nil, mine: nil, waiting_on: nil, person: nil, repo: nil, track: nil

  def call
    @tasks = Task.where(id: TaskItem.visible_to(user).select(:task_id))

    filter_mine!
    filter_waiting_on!
    filter_person!
    filter_repo!
    filter_track!

    @tasks
  end

  private
  def filter_mine!
    return unless user && mine

    @tasks = case mine
             when :waiting_on then @tasks.where(id: TaskPerson.waiting_on.where(user:).select(:task_id))
             when :contributed then @tasks.where(id: TaskPerson.contributor.where(user:).select(:task_id))
             when :watching then @tasks.where(id: TaskWatch.watching.where(user:).select(:task_id))
             end
  end

  def filter_waiting_on!
    return unless waiting_on

    @tasks = @tasks.where(id: TaskPerson.waiting_on.where(user: waiting_on).select(:task_id))
  end

  def filter_person!
    return unless person

    @tasks = @tasks.where(id: TaskPerson.where(user: person).select(:task_id))
  end

  def filter_repo!
    return unless repo

    @tasks = @tasks.where(id: github_items_in(repo).select(:task_id))
  end

  def filter_track!
    return unless track

    threads = Forum::Thread.visible_to(user).where(track:)
    @tasks = @tasks.where(id: github_items_in(track_repos).or(TaskItem.for_items(threads)).select(:task_id))
  end

  def github_items_in(repos)
    TaskItem.for_items(
      Github::Issue.where(private_repo: false, repo: repos),
      Github::PullRequest.where(private_repo: false, repo: repos)
    )
  end

  # The repos linked to tasks that belong to the track, such as
  # exercism/ruby and exercism/ruby-test-runner.
  def track_repos = linked_repos.select { |repo| Track.slug_from_repo(repo) == track.slug }

  def linked_repos
    [Github::Issue, Github::PullRequest].flat_map do |model|
      model.where(id: TaskItem.where(item_type: model.name).select(:item_id)).distinct.pluck(:repo)
    end.uniq
  end
end
