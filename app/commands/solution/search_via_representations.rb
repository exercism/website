class Solution::SearchViaRepresentations
  include Mandate

  DEFAULT_PAGE = 1
  DEFAULT_PER = 24
  MIN_CRITERIA_LENGTH = 3

  def self.default_per
    DEFAULT_PER
  end

  def initialize(exercise, page: nil, per: nil, order: nil, criteria: nil)
    @exercise = exercise
    @page = page.present? && page.to_i.positive? ? page.to_i : DEFAULT_PAGE
    @per = per.present? && per.to_i.positive? ? per.to_i : self.class.default_per
    @order = order&.to_sym || :most_popular
    @criteria = criteria.to_s.strip
  end

  def call
    return search_by_username if criteria.length >= MIN_CRITERIA_LENGTH

    @representations = exercise.representations.where('num_published_solutions > 0')

    sort!
    paginate!

    @representations = @representations.includes(:prestigious_solution).page(page).per(per)

    Kaminari.paginate_array(@representations.map(&:prestigious_solution).compact, total_count: @representations.total_count).
      page(page).per(per)
  end

  private
  attr_reader :exercise, :per, :page, :order, :criteria

  # Lists every group that has a published solution by a user whose handle
  # starts with the criteria. Each group shows the oldest of those solutions,
  # which can differ from the group's featured solution.
  def search_by_username
    solutions = Solution.where(id: matching_solution_ids).
      joins(:published_exercise_representation).
      where(exercise_representations: { exercise_id: exercise.id }).
      includes(:published_exercise_representation)
    solutions = sort_solutions(solutions).page(page).per(per)

    Kaminari.paginate_array(solutions.to_a, total_count: solutions.total_count).
      page(page).per(per)
  end

  def matching_solution_ids
    Solution.published.
      where(exercise_id: exercise.id, user_id: User.where_starts_with(:handle, criteria).select(:id)).
      where.not(published_exercise_representation_id: nil).
      reorder(:published_exercise_representation_id, :id).
      select("DISTINCT ON (solutions.published_exercise_representation_id) solutions.id")
  end

  def sort_solutions(solutions)
    case order
    when :newest
      solutions.order('solutions.id': :desc)
    when :oldest
      solutions.order('solutions.id': :asc)
    when :fewest_loc
      solutions.order('solutions.num_loc': :asc, id: :asc)
    when :highest_reputation
      # This is not track-specific reputation.
      solutions.joins(:user).order('users.reputation': :desc, id: :asc)
    else # :most_popular
      solutions.order('exercise_representations.num_published_solutions': :desc, 'exercise_representations.id': :asc)
    end
  end

  def sort!
    case order
    when :newest
      @representations = @representations.where.not(prestigious_solution_id: nil).order(prestigious_solution_id: :desc)
    when :oldest
      @representations = @representations.where.not(prestigious_solution_id: nil).order(prestigious_solution_id: :asc)
    when :fewest_loc
      @representations = @representations.joins(:prestigious_solution).order('solutions.num_loc': :asc)
    when :highest_reputation
      # This is not track-specific reputation.
      @representations = @representations.joins(prestigious_solution: :user).order('users.reputation': :desc)
    else # :most_popular
      @representations = @representations.order(num_published_solutions: :desc, id: :asc)
    end
  end

  def paginate!
    @representations = @representations.
      page(page).
      per(per)
  end
end
