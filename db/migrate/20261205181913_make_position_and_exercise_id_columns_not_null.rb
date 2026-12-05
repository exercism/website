# Production has no NULLs in these columns (checked 2026-12-05). It gets the
# same change by hand, as:
#
#   ALTER TABLE exercise_approaches MODIFY position tinyint NOT NULL, ALGORITHM=INPLACE, LOCK=NONE;
#   ALTER TABLE exercise_articles MODIFY position tinyint NOT NULL, ALGORITHM=INPLACE, LOCK=NONE;
#   ALTER TABLE user_track_viewed_community_solutions MODIFY exercise_id bigint NOT NULL, ALGORITHM=INPLACE, LOCK=NONE;
#   ALTER TABLE user_track_viewed_exercise_approaches MODIFY exercise_id bigint NOT NULL, ALGORITHM=INPLACE, LOCK=NONE;
class MakePositionAndExerciseIdColumnsNotNull < ActiveRecord::Migration[7.1]
  def change
    return if Rails.env.production?

    change_column_null :exercise_approaches, :position, false
    change_column_null :exercise_articles, :position, false
    change_column_null :user_track_viewed_community_solutions, :exercise_id, false
    change_column_null :user_track_viewed_exercise_approaches, :exercise_id, false
  end
end
