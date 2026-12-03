class Moderation::ReviewUsersController < Moderation::BaseController
  def index
    render_moderation_page "Moderation/ReviewUsers/Index", props: { users: -> { users } }
  end

  private
  def users
    Moderation::SerializeUsersToCheck.(
      Moderation::RetrieveUsersInPurgatory.().to_a,
      Moderation::RetrieveOpenItems.(:users).to_a
    )
  end
end
