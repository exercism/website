# Renames a thread. Jev checks a thread's title with its opening post, so the
# opening post is checked again, as it is when its content is edited.
class Forum::Thread::UpdateTitle
  include Mandate

  initialize_with :thread, :title

  def call
    return thread unless update_title!

    Moderation::Moderate.(thread.first_post, edited: true)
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
