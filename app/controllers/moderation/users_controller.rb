class Moderation::UsersController < Moderation::BaseController
  helper_method :sort_state, :next_dir
  before_action :use_user, only: %i[create approve disable reverse]

  def index
    load_purgatory_users
    load_open_items
    @users = Moderation::RetrieveRestrictedUsers.(page: params[:page], sort: params[:sort], dir: params[:dir])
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
  def load_purgatory_users
    @purgatory_users = Moderation::RetrieveUsersInPurgatory.().to_a
    @actions_by_user = ModerationAction.where(user_id: @purgatory_users.map(&:id)).
      includes(:actor).order(id: :desc).group_by(&:user_id)
  end

  def load_open_items
    items = ModerationItem.open_items.includes(:subject, :user, :reporter).order(:id).limit(200).to_a
    user_items, @content_items = items.partition(&:user_item?)
    @user_items_by_user = user_items.group_by(&:user_id)
    @flagged_users = user_items.reject { |item| item.user.in_purgatory? }
    load_reporter_history(items)
  end

  def load_reporter_history(items)
    reporter_ids = items.filter_map(&:reporter_id).uniq
    reports = ModerationItem.where(reporter_id: reporter_ids, source: :report)
    @reports_made = reports.group(:reporter_id).count
    @reports_dismissed = reports.where(state: :dismissed).group(:reporter_id).count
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

  def decide(notice)
    yield
    redirect_to_list notice:
  rescue User::CannotBeRestrictedError => e
    redirect_to_list alert: e.message
  end

  def redirect_to_list(**flash)
    redirect_to moderation_users_path(page: params[:page].presence, sort: params[:sort].presence, dir: params[:dir].presence), **flash
  end
end
