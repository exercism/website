# The mentor inbox counts a mentor's discussions, in total and by track, and
# leaves out students in purgatory. Reading the student and track through each
# discussion's solution and exercise meant one solution lookup per discussion,
# which took several seconds for mentors with thousands of discussions. With the
# student and track stored on the discussion, the counts read only this index.
#
# The student follows the solution's user, so a discussion moves to the ghost
# user when its solution does (UserTrack::Reset).
#
# On production this is applied by hand:
#
#   ALTER TABLE mentor_discussions ADD COLUMN student_id bigint, ADD COLUMN track_id bigint;
#   -- Backfill in batches of ids, repeated after the deploy for rows created in between:
#   UPDATE mentor_discussions SET student_id = solutions.user_id, track_id = exercises.track_id
#     FROM solutions INNER JOIN exercises ON exercises.id = solutions.exercise_id
#     WHERE solutions.id = mentor_discussions.solution_id AND mentor_discussions.student_id IS NULL;
#   CREATE INDEX CONCURRENTLY index_mentor_discussions_on_mentor_id_status_student_track
#     ON mentor_discussions (mentor_id, status) INCLUDE (student_id, track_id);
#   DROP INDEX CONCURRENTLY index_mentor_discussions_on_mentor_id_and_status;
#   ALTER TABLE mentor_discussions ADD CONSTRAINT mentor_discussions_student_id_not_null CHECK (student_id IS NOT NULL) NOT VALID;
#   ALTER TABLE mentor_discussions VALIDATE CONSTRAINT mentor_discussions_student_id_not_null;
#   ALTER TABLE mentor_discussions ALTER COLUMN student_id SET NOT NULL;
#   ALTER TABLE mentor_discussions DROP CONSTRAINT mentor_discussions_student_id_not_null;
#   (and the same four statements for track_id)
class AddStudentIdAndTrackIdToMentorDiscussions < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  def up
    return if Rails.env.production?

    add_column :mentor_discussions, :student_id, :bigint
    add_column :mentor_discussions, :track_id, :bigint

    execute <<~SQL
      UPDATE mentor_discussions SET student_id = solutions.user_id, track_id = exercises.track_id
      FROM solutions INNER JOIN exercises ON exercises.id = solutions.exercise_id
      WHERE solutions.id = mentor_discussions.solution_id
    SQL

    change_column_null :mentor_discussions, :student_id, false
    change_column_null :mentor_discussions, :track_id, false

    add_index :mentor_discussions, %i[mentor_id status],
      include: %i[student_id track_id],
      name: "index_mentor_discussions_on_mentor_id_status_student_track",
      algorithm: :concurrently
    remove_index :mentor_discussions, name: "index_mentor_discussions_on_mentor_id_and_status",
      algorithm: :concurrently
  end

  def down
    return if Rails.env.production?

    add_index :mentor_discussions, %i[mentor_id status],
      name: "index_mentor_discussions_on_mentor_id_and_status",
      algorithm: :concurrently
    remove_index :mentor_discussions, name: "index_mentor_discussions_on_mentor_id_status_student_track",
      algorithm: :concurrently

    remove_column :mentor_discussions, :track_id
    remove_column :mentor_discussions, :student_id
  end
end
