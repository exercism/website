class AwardForumReputationJob < ApplicationJob
  queue_as :dribble

  def perform = Forum::Thread.awaiting_reputation.find_each { |thread| Forum::Thread::AwardReputation.(thread) }
end
