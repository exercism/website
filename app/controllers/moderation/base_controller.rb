# The moderation pages render with the page objects in app/inertia/moderation.
class Moderation::BaseController < ApplicationController
  before_action :ensure_moderator!
end
