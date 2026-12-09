# Forum::Thread::RecordAnonymousView only needs a signed-out visitor's view for
# a day, to count them once per thread.
class DeleteExpiredForumAnonymousViewsJob < ApplicationJob
  queue_as :dribble

  def perform = Forum::ThreadAnonymousView.expired.in_batches(of: 10_000).delete_all
end
