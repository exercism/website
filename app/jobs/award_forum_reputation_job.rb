# Queues a job for each thread that is ready to be scored, so that one thread
# that fails doesn't hold up the others.
class AwardForumReputationJob < ApplicationJob
  queue_as :dribble

  def perform
    Forum::Thread.awaiting_reputation.not_queued_for_reputation.find_each do |thread|
      thread.update_column(:reputation_queued_at, Time.current)
      AwardForumThreadReputationJob.perform_later(thread)
    end
  end
end
