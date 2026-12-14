# The disabled users, with the most recent moderation actions
# (pages/Moderation/Users/Index.tsx)
class Inertia::Moderation::Users < Inertia::Moderation::Page
  NUM_RECENT_ACTIONS = 20

  component "Moderation/Users/Index"

  # page, sort, dir and criteria come from the query string.
  def initialize(user, controller_path, page:, sort:, dir:, criteria:)
    super(user, controller_path)

    @page = page
    @sort = sort
    @dir = dir
    @criteria = criteria
  end

  def props
    {
      **super,
      users: computed { SerializePaginatedCollection.(users, serializer: Moderation::SerializeDisabledUsers) },
      recent_actions: computed { Moderation::SerializeActions.(recent_actions) },
      sort: { column: sort, direction: dir },
      criteria:,
      links: {
        self: helpers.moderation_users_path,
        disable: helpers.api_moderation_users_path
      }
    }
  end

  private
  attr_reader :page, :sort, :dir, :criteria

  def users = Moderation::RetrieveDisabledUsers.(page:, sort:, dir:, criteria:)
  def recent_actions = ModerationAction.includes(:actor, :user).order(id: :desc).limit(NUM_RECENT_ACTIONS)
end
