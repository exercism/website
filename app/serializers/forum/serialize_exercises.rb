# The exercises of a track, for the exercise pickers.
class Forum::SerializeExercises
  include Mandate

  initialize_with :exercises

  def call = exercises.map { |exercise| { slug: exercise.slug, title: exercise.title, icon_url: exercise.icon_url } }
end
