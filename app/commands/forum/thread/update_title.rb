# Renames a thread.
class Forum::Thread::UpdateTitle
  include Mandate

  initialize_with :thread, :title

  def call
    return thread unless update_title!

    Forum::Thread::NotifyReaders.(thread)
    thread
  end

  private
  # Returns whether the title changed.
  def update_title!
    thread.with_lock do
      next false if title == thread.title

      thread.update!(title:)
    end
  end
end
