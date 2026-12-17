# What the user has done, and can do, with a thread and the posts on one of its pages.
class Forum::SerializeThreadViewerState
  include Mandate

  initialize_with :thread, :posts, :user

  def call
    return nil if user.nil?

    {
      liked_post_ids: Forum::Like.where(user:, post_id: posts.map(&:id)).pluck(:post_id),
      editable_post_ids: posts.select { |post| post.editable_by?(user) }.map(&:id),
      deletable_post_ids: posts.select { |post| post.deletable_by?(user) }.map(&:id),
      # What deleting the opening post would do, so the page can say so first.
      deleting_opening_post_deletes_thread: thread.deleted_with_opening_post?,
      # Once the opening post is deleted, the page offers this in its place.
      can_delete_thread: thread.deletable_by?(user),
      can_edit_title: thread.title_editable_by?(user),
      can_mark_resolution: thread.resolution_markable_by?(user),
      can_reply: thread.accepts_replies_from?(user),
      is_watching: Forum::ThreadWatch.watching.exists?(user:, thread:),
      # Users who can report see the Flag button on other people's posts.
      can_report: user.can_report?,
      reported_post_ids: Moderation::RetrieveReportedIds.(posts, user)
    }
  end
end
