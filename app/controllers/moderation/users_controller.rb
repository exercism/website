class Moderation::UsersController < Moderation::BaseController
  NUM_RECENT_ACTIONS = 20

  def index
    render_moderation_page "Moderation/Users/Index", props: {
      users: -> { SerializePaginatedCollection.(users, serializer: Moderation::SerializeDisabledUsers) },
      recent_actions: -> { Moderation::SerializeActions.(recent_actions) },
      sort: { column: params[:sort], direction: params[:dir] },
      links: { self: moderation_users_path, disable: api_moderation_users_path }
    }
  end

  private
  def users = Moderation::RetrieveDisabledUsers.(page: params[:page], sort: params[:sort], dir: params[:dir])
  def recent_actions = ModerationAction.includes(:actor, :user).order(id: :desc).limit(NUM_RECENT_ACTIONS)
end
