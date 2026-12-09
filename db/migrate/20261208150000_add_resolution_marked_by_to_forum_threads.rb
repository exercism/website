class AddResolutionMarkedByToForumThreads < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    # Who marked the thread's answer: its author or a moderator.
    add_reference :forum_threads, :resolution_marked_by, foreign_key: { to_table: :users, on_delete: :nullify }
  end
end
