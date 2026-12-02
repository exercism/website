class Admin::DisabledUsersController < Admin::BaseController
  before_action :ensure_admin!
  before_action :use_user, only: %i[create destroy]

  def index
    @users = User::RetrieveDisabledUsers.(page: params[:page])
  end

  def create
    return redirect_to_list alert: "You can't disable your own account. Ask another admin to do it." if @user == current_user

    User::Disable.(@user)
    redirect_to_list notice: "#{@user.handle} is now disabled."
  end

  def destroy
    User::Enable.(@user)
    redirect_to_list notice: "#{@user.handle} is enabled again."
  end

  private
  def use_user
    handle = (params[:handle] || params[:id]).to_s.strip
    @user = User.find_by(handle:)
    redirect_to_list alert: "Could not find a user with the handle \"#{handle}\"." unless @user
  end

  def redirect_to_list(**flash)
    redirect_to admin_disabled_users_path(page: params[:page].presence), **flash
  end
end
