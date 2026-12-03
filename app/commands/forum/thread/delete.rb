# Deletes a thread by hiding it from everyone but moderators. Its posts stay as
# they are, so moderators can still read it. Its category and tags stop counting it.
class Forum::Thread::Delete
  include Mandate

  initialize_with :thread

  def call
    deleted = thread.with_lock do
      next false if thread.deleted?

      thread.update!(deleted_at: Time.current)
      true
    end
    return unless deleted

    Forum::Category.where(id: thread.category_id).where("threads_count > 0").update_all("threads_count = threads_count - 1")
    Forum::Tag.where(id: thread.thread_tags.select(:tag_id)).where("threads_count > 0").
      update_all("threads_count = threads_count - 1")
  end
end
