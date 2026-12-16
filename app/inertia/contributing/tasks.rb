# The list of tasks at /contributing/tasks (pages/Contributing/Tasks/Index.tsx).
# Anyone can see it. Each person sees only the tasks with an item they could
# open themselves. The filters come from the query string.
class Inertia::Contributing::Tasks < Inertia::Page
  component "Contributing/Tasks/Index"
  access :public
  canonical_url :contributing_tasks_url

  # mine is one of Task::Filter::MINE. waiting_on and person are users, repo
  # is a repo's full name and track is a Track.
  def initialize(user, page:, mine: nil, waiting_on: nil, person: nil, repo: nil, track: nil)
    super()

    @user = user
    @page = page
    @mine = mine
    @waiting_on = waiting_on
    @person = person
    @repo = repo
    @track = track
  end

  def props
    {
      viewer: ::Forum::SerializeViewer.(user),
      tasks: computed { SerializePaginatedCollection.(tasks, serializer: ::Task::SerializeForViewer, serializer_args: [user]) },
      counts: computed { counts },
      filters: {
        mine:,
        waiting_on: waiting_on&.handle,
        person: person&.handle,
        repo:,
        track: track&.slug
      },
      choices: computed { choices }
    }
  end

  private
  attr_reader :user, :page, :mine, :waiting_on, :person, :repo, :track

  memoize
  def tasks = ::Task::Retrieve.(user:, page:, mine:, waiting_on:, person:, repo:, track:)

  # How many tasks are in each of the viewer's own lists. A signed-out visitor
  # has none.
  def counts
    return nil unless user

    ::Task::Filter::MINE.index_with { |list| ::Task::Filter.(user:, mine: list).count }.
      merge(all: ::Task::Filter.(user:).count)
  end

  # What the filters offer: the repos, tracks and people of the tasks the
  # viewer can see.
  def choices
    {
      repos: visible_repos,
      tracks: Track.where(slug: visible_repos.map { |repo| Track.slug_from_repo(repo) }).
        or(Track.where(id: visible_threads.where.not(track_id: nil).select(:track_id))).
        order(:title).map { |track| ::Forum::SerializeTrack.(track) },
      people: User.where(id: TaskPerson.where(task_id: visible_task_ids).select(:user_id)).
        order(:handle).map { |user| { handle: user.handle, avatar_url: user.avatar_url } }
    }
  end

  memoize
  def visible_repos
    [Github::Issue, Github::PullRequest].flat_map do |model|
      model.where(private_repo: false, id: TaskItem.where(item_type: model.name).select(:item_id)).distinct.pluck(:repo)
    end.uniq.sort
  end

  def visible_threads = Forum::Thread.visible_to(user).where(id: TaskItem.where(item_type: "Forum::Thread").select(:item_id))

  def visible_task_ids = TaskItem.visible_to(user).select(:task_id)
end
