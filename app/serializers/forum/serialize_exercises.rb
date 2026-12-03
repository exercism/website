# The exercises of a track, for the composer's exercise picker.
class Forum::SerializeExercises
  include Mandate

  initialize_with :exercises

  def call = exercises.map { |exercise| { slug: exercise.slug, title: exercise.title } }
end
