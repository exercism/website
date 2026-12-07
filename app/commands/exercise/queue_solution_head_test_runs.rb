class Exercise::QueueSolutionHeadTestRuns
  include Mandate

  queue_as :default

  initialize_with :exercise

  def call
    # A tutorial exercise has a huge number of published solutions, and its
    # community solutions pages are never shown. Each solution still gets a
    # head test run the next time it is updated (see Solution's after_update_commit).
    return if exercise.tutorial?

    exercise.solutions.published.find_each do |solution|
      # This is n+2 hell.
      Solution::QueueHeadTestRun.(solution)
    end
  end
end
