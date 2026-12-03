class Moderation::UsersController < Moderation::BaseController
  helper_method :sort_state, :next_dir
  before_action :use_user, only: %i[create approve disable reverse]

  def index
    @users = Moderation::RetrieveDisabledUsers.(page: params[:page], sort: params[:sort], dir: params[:dir])
    @recent_actions = ModerationAction.includes(:actor, :user).order(id: :desc).limit(20)
  end

  def create = disable

  def approve
    decide "#{@user.handle} is approved." do
      Moderation::ApproveUser.(@user, current_user, reason: params[:reason])
    end
  end

  def disable
    decide "#{@user.handle} is now disabled." do
      Moderation::UpdateUserStatus.(@user, :disabled, current_user, reason: params[:reason])
    end
  end

  def reverse
    decide "#{@user.handle} is back to normal." do
      Moderation::UpdateUserStatus.(@user, :none, current_user, reason: params[:reason])
    end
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

  def decide(notice)
    yield
    redirect_to_list notice:
  rescue User::CannotBeRestrictedError => e
    redirect_to_list alert: e.message
  end

  def redirect_to_list(**flash)
    return_to_page moderation_users_path, **flash
  end
end
