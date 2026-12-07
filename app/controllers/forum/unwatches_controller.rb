# The page that a forum email's Unwatch link opens. It works without signing in,
# because the token in the link says who and what (see Forum::UnwatchToken).
# Like the unsubscribe page, opening the link only shows the page, and the
# button makes the change, so a mail scanner that follows links changes
# nothing. If the email came from a watched category, the page offers to stop
# watching the category as well as muting the thread.
class Forum::UnwatchesController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :ensure_onboarded!

  before_action :use_token!

  def show; end

  def update
    case params[:what]
    when "category"
      Forum::Category::Unwatch.(@token.category, @token.user) if @token.category
    else
      Forum::Thread::Unwatch.(@token.thread, @token.user)
    end

    redirect_to forum_unwatch_path(token: params[:token]), notice: "Done. You won't get emails about it any more."
  end

  private
  def use_token!
    @token = Forum::UnwatchToken.read(params[:token])
    render :invalid, status: :not_found unless @token
  end
end
