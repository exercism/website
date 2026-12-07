class Moderation::BlockedDomainsController < Moderation::BaseController
  def index
    render inertia_page: Inertia::Moderation::BlockedDomains.new(current_user, controller_path)
  end
end
