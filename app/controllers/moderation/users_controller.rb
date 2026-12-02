class Moderation::UsersController < Moderation::BaseController
  helper_method :sort_state, :next_dir
  before_action :use_user, only: %i[create disable enable shadow_ban unshadow_ban]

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

  def disable
    restrict { User::Disable.(@user, current_user) }
    flash_done "#{@user.handle} is now disabled."
  end

  def enable
    User::Enable.(@user, current_user)
    flash_done "#{@user.handle} is enabled again."
  end

  def shadow_ban
    restrict { User::ShadowBan.(@user, current_user) }
    flash_done "#{@user.handle} is now shadow banned."
  end

  def unshadow_ban
    User::RemoveShadowBan.(@user, current_user)
    flash_done "The shadow ban on #{@user.handle} is removed."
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

  def restrict
    yield
  rescue User::CannotBeRestrictedError => e
    @error = e.message
  end

  def flash_done(notice)
    @error ? redirect_to_list(alert: @error) : redirect_to_list(notice:)
  end

  def redirect_to_list(**flash)
    redirect_to moderation_users_path(page: params[:page].presence, sort: params[:sort].presence, dir: params[:dir].presence), **flash
  end
end
