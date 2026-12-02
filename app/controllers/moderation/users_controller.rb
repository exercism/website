class Moderation::UsersController < Moderation::BaseController
  helper_method :sort_state, :next_dir
  before_action :use_user, only: %i[create approve disable enable shadow_ban unshadow_ban]

  def index
    @users = User::RetrieveRestrictedUsers.(page: params[:page], sort: params[:sort], dir: params[:dir])
    @recent_actions = ModerationAction.includes(:actor, :user).order(id: :desc).limit(20)
  end

  def create
    case params[:restriction]
    when "disable" then disable
    when "shadow_ban" then shadow_ban
    else redirect_to_list alert: "Choose a restriction."
    end
  end

  def approve
    set_status :none, "#{@user.handle} is approved."
  end

  def disable
    set_status :disabled, "#{@user.handle} is now disabled."
  end

  def enable
    set_status :none, "#{@user.handle} is enabled again."
  end

  def shadow_ban
    set_status :shadow_banned, "#{@user.handle} is now shadow banned."
  end

  def unshadow_ban
    set_status :none, "The shadow ban on #{@user.handle} is removed."
  end

  private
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
