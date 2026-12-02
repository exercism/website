class Community::StoriesController < ApplicationController
  skip_before_action :authenticate_user!

  def index
    @community_stories = CommunityStory.published.includes(:interviewee).ordered_by_recency
  end

  def show
    @story = CommunityStory.find(params[:id])
    @other_stories = CommunityStory.includes(:interviewee).ordered_by_recency.first(3)
  end
end
