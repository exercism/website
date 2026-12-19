class Exercise::Representation::FindOrCreate
  include Mandate

  initialize_with :submission, :ast, :ast_digest, :mapping, :representer_version, :exercise_version, :last_submitted_at

  def call
    Exercise::Representation.find_create_or_find_by!(
      exercise:, ast_digest:, representer_version:, exercise_version:
    ) do |rep|
      rep.source_submission = submission
      rep.ast = ast
      rep.mapping = mapping
      rep.last_submitted_at = last_submitted_at

      # The column defaults to 1. UpdateNumSubmissions treats a positive
      # count as proof that a submission has passed, so a new representation
      # has to start at 0 until it has one.
      rep.num_submissions = 0
    end
  end

  delegate :exercise, to: :submission
end
