# Renames a thread. A new title from the thread's author goes to Jev, which
# never hides anything (see Moderation::CheckReplacement). A moderator's rename
# isn't checked, and nor is putting an old title back.
class Forum::Thread::UpdateTitle
  include Mandate

  initialize_with :thread, :title, actor: nil

  def call
    return thread unless update_title!

    check_title!
    Forum::Thread::NotifyReaders.(thread)
    thread
  end

  private
  # Returns whether the title changed.
  def update_title!
    thread.with_lock do
      next false if title == thread.title

      @previous_title = thread.title
      thread.update!(title:)
    end
  end

  def check_title!
    return unless renamed_by_author?

    Moderation::CheckReplacement.defer(
      subject: thread, author: actor, text: title, replaced_text: @previous_title, record: thread.first_post
    )
  end

  def renamed_by_author? = actor.present? && actor.id == thread.user_id && !Forum.moderator?(actor)
end
