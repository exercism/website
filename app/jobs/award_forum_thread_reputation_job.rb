# If Jev times out or fails, Sidekiq tries again a few times over the next few
# minutes. After that, AwardForumReputationJob queues the thread again the
# next day.
class AwardForumThreadReputationJob < ApplicationJob
  queue_as :dribble
  sidekiq_options retry: 5

  def perform(thread) = Forum::Thread::AwardReputation.(thread)
end
