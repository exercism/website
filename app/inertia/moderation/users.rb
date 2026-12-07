# The disabled users, with the most recent moderation actions
# (pages/Moderation/Users/Index.tsx)
class Inertia::Moderation::Users < Inertia::Moderation::Page
  NUM_RECENT_ACTIONS = 20

  component "Moderation/Users/Index"

  # page, sort and dir come from the query string.
  def initialize(user, controller_path, page:, sort:, dir:)
    super(user, controller_path)

    @page = page
    @sort = sort
    @dir = dir
  end

  def props
    {
      **super,
      users: computed { SerializePaginatedCollection.(users, serializer: Moderation::SerializeDisabledUsers) },
      recent_actions: computed { Moderation::SerializeActions.(recent_actions) },
      sort: { column: sort, direction: dir },
      links: {
        self: helpers.moderation_users_path,
        disable: helpers.api_moderation_users_path
      }
    }
  end

  private
  attr_reader :page, :sort, :dir

  def users = Moderation::RetrieveDisabledUsers.(page:, sort:, dir:)
  def recent_actions = ModerationAction.includes(:actor, :user).order(id: :desc).limit(NUM_RECENT_ACTIONS)
end
