# The mentor inbox lists a mentor's discussions newest first, 10 at a time, and
# filters out shadow-banned students through each discussion's solution. With
# only (mentor_id, status), Postgres read every matching discussion and looked
# up its solution before sorting: 7.4s cold for a mentor with 5,300 finished
# discussions. With this index it reads the newest ones and stops at 10 (5ms).
# It was created on production by hand:
#
#   CREATE INDEX CONCURRENTLY index_mentor_discussions_on_mentor_id_and_updated_at
#     ON mentor_discussions (mentor_id, updated_at DESC, id DESC);
class AddMentorDiscussionsMentorIdAndUpdatedAtIndex < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_index :mentor_discussions, %i[mentor_id updated_at id],
      order: { updated_at: :desc, id: :desc },
      name: "index_mentor_discussions_on_mentor_id_and_updated_at",
      algorithm: :concurrently, if_not_exists: true
  end

  def down
    return if Rails.env.production?

    remove_index :mentor_discussions, name: "index_mentor_discussions_on_mentor_id_and_updated_at",
      algorithm: :concurrently, if_exists: true
  end
end
