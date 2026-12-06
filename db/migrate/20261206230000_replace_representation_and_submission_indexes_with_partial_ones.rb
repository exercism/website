# Most rows on these tables never match the queries these indexes serve, so
# the indexes only need the rows that do. Smaller indexes stay in memory, and
# a row outside an index's condition is never written to it.
#
# - exercise_representations: the automation queue only lists representations
#   with no feedback and more than one submission (about 7% of rows), and only
#   1,374 of 6.68M representations have feedback. 16 full indexes (about
#   2.9 GB) become 6 partial ones.
# - submissions: 0.1% of submissions have an approach.
# - solutions: 58% of solutions have no published representation.
# - user_tracks: Recache only reads reputations above 0. This index lets it
#   read the reputation without visiting the table.
#
# These changes are made on production by hand, with the same names and
# definitions, using CREATE INDEX CONCURRENTLY and DROP INDEX CONCURRENTLY.
class ReplaceRepresentationAndSubmissionIndexesWithPartialOnes < ActiveRecord::Migration[7.2]
  disable_ddl_transaction!

  OLD_REPRESENTATION_INDEXES = %w[
    search_track_1 search_track_2 search_track_3 search_track_4 search_track_5 search_ex_1
    index_exercise_representation_author_exercise_last_submitted_at
    index_exercise_representation_author_exercise_num_submissions
    index_exercise_representation_author_track_last_submitted_at
    index_exercise_representation_type_exercise_num_submissions
    index_exercise_representation_type_track_last_submitted_at
    index_exercise_representation_type_track_num_submissions
    exercise_representations_staff_context_3
    index_on_exercise_representations_covering_1
    index_exercise_representations_on_feedback_author_id
    index_exercise_representations_on_feedback_editor_id
  ].freeze
  private_constant :OLD_REPRESENTATION_INDEXES

  QUEUE = "feedback_type IS NULL AND num_submissions > 1".freeze
  private_constant :QUEUE

  def up
    return if Rails.env.production?

    add_index :exercise_representations, %i[track_id representer_version num_submissions],
      order: { num_submissions: :desc }, where: QUEUE,
      name: "index_exercise_representations_queue_by_submissions", algorithm: :concurrently, if_not_exists: true
    add_index :exercise_representations, %i[track_id representer_version last_submitted_at],
      order: { last_submitted_at: :desc }, where: QUEUE,
      name: "index_exercise_representations_queue_by_recent", algorithm: :concurrently, if_not_exists: true
    add_index :exercise_representations, %i[exercise_id representer_version num_submissions],
      order: { num_submissions: :desc }, where: QUEUE,
      name: "index_exercise_representations_queue_by_exercise", algorithm: :concurrently, if_not_exists: true
    add_index :exercise_representations, %i[track_id representer_version],
      where: "feedback_type IS NOT NULL",
      name: "index_exercise_representations_with_feedback", algorithm: :concurrently, if_not_exists: true
    add_index :exercise_representations, :feedback_author_id,
      where: "feedback_author_id IS NOT NULL",
      name: "index_exercise_representations_feedback_author", algorithm: :concurrently, if_not_exists: true
    add_index :exercise_representations, :feedback_editor_id,
      where: "feedback_editor_id IS NOT NULL",
      name: "index_exercise_representations_feedback_editor", algorithm: :concurrently, if_not_exists: true
    OLD_REPRESENTATION_INDEXES.each do |name|
      remove_index :exercise_representations, name:, algorithm: :concurrently, if_exists: true
    end

    add_index :submissions, %i[approach_id solution_id],
      where: "approach_id IS NOT NULL",
      name: "index_submissions_with_approach", algorithm: :concurrently, if_not_exists: true
    remove_index :submissions, name: "index_submissions_on_approach_id_and_solution_id",
      algorithm: :concurrently, if_exists: true

    remove_index :solutions, name: "index_solutions_er_lookup", algorithm: :concurrently, if_exists: true
    add_index :solutions, %i[published_exercise_representation_id status user_id],
      where: "published_exercise_representation_id IS NOT NULL",
      name: "index_solutions_er_lookup", algorithm: :concurrently, if_not_exists: true

    add_index :user_tracks, %i[track_id user_id],
      include: :reputation, where: "reputation > 0",
      name: "index_user_tracks_with_reputation", algorithm: :concurrently, if_not_exists: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
