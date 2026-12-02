class Moderation::UsersController < Moderation::BaseController
  helper_method :sort_state, :next_dir
  before_action :use_user, only: %i[create approve disable reverse]

  def index
    load_purgatory_users
    @users = User::RetrieveRestrictedUsers.(page: params[:page], sort: params[:sort], dir: params[:dir])
    @recent_actions = ModerationAction.includes(:actor, :user).order(id: :desc).limit(20)
  end

  def create
    case params[:decision]
    when "approve" then approve
    when "disable" then disable
    else redirect_to_list alert: "Choose approve or disable."
    end
  end

  def approve
    set_status :approved, "#{@user.handle} is approved."
  end

  def disable
    set_status :disabled, "#{@user.handle} is now disabled."
  end

  def reverse
    set_status :none, "#{@user.handle} is back to normal."
  end

  private
  def load_purgatory_users
    @purgatory_users = User::RetrieveUsersInPurgatory.().to_a
    @actions_by_user = ModerationAction.where(user_id: @purgatory_users.map(&:id)).
      includes(:actor).order(id: :desc).group_by(&:user_id)
  end

  # The value for a column header's aria-sort attribute.
  def sort_state(column)
    return "none" unless params[:sort] == column

    params[:dir] == "desc" ? "descending" : "ascending"
  end

  # Clicking the column that is already sorted ascending reverses it.
  def next_dir(column)
    sort_state(column) == "ascending" ? "desc" : "asc"
  end

  def use_user
    handle = (params[:handle] || params[:id]).to_s.strip
    @user = User.find_by(handle:)
    redirect_to_list alert: "Could not find a user with the handle \"#{handle}\"." unless @user
  end

  def set_status(status, notice)
    User::SetModerationStatus.(@user, status, current_user, reason: params[:reason])
    redirect_to_list notice:
  rescue User::CannotBeRestrictedError => e
    redirect_to_list alert: e.message
  end

  def redirect_to_list(**flash)
    redirect_to moderation_users_path(page: params[:page].presence, sort: params[:sort].presence, dir: params[:dir].presence), **flash
  end
end
