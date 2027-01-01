module Temp
  class WorldsController < ApplicationController
    skip_before_action :authenticate_user!

    def show
      render inertia_page: Inertia::Temp::Worlds.new(params[:engine])
    end
  end
end
