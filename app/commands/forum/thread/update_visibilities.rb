# Works out forum_threads.visible for many threads in one query, with the
# rule in Forum::Thread::UpdateVisibility. A user going into or out of
# purgatory, or being disabled or enabled again, can change every thread they
# started or replied to, and a reset account's posts all move to the ghost
# user. Only the threads whose answer changes are written.
class Forum::Thread::UpdateVisibilities
  include Mandate

  initialize_with :threads

  def call
    threads.where("forum_threads.visible <> (#{visible_sql})").update_all("visible = NOT visible")
  end

  private
  def visible_sql
    Forum::Thread.sanitize_sql_array([<<~SQL.squish, sql_values])
      NOT ((
        #{Forum::Thread.held_by_author_sql('forum_threads')}
        OR EXISTS (
          SELECT 1 FROM forum_posts opening_posts
          WHERE opening_posts.thread_id = forum_threads.id AND opening_posts.number = 1
            AND opening_posts.moderation_status IN (:held)
        )
      ) AND NOT EXISTS (
        SELECT 1 FROM forum_posts replies
        WHERE replies.thread_id = forum_threads.id AND replies.number > 1
          AND replies.user_id <> forum_threads.user_id
          AND #{Forum::Post.shown_to_others_sql('replies')}
      ))
    SQL
  end

  def sql_values
    {
      held: Forum::Thread::UpdateVisibility::HELD_OPENING_POST_STATUSES.map { |status| Forum::Post.moderation_statuses[status] }
    }
  end
end
