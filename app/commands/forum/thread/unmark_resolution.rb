class Forum::Thread::UnmarkResolution
  include Mandate

  initialize_with :thread

  def call
    thread.update!(resolution_post: nil, resolution_marked_by: nil, reputation_awarded: false)
    Forum::Thread::NotifyReaders.(thread)
  end
end
