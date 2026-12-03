class Moderation::BaseController < ApplicationController
  before_action :ensure_moderator!

  layout "admin"

  private
  # Sends the moderator back to the page they acted on, keeping its sort and page.
  def return_to_page(fallback, **flash)
    redirect_back_or_to fallback, allow_other_host: false, **flash
  end
end
