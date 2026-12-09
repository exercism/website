class DeleteAbandonedForumUploadsJob < ApplicationJob
  queue_as :dribble

  def perform = Forum::Upload::DeleteAbandoned.()
end
