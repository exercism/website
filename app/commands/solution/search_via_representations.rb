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
  #
  # The matching ids are loaded once and give the total count, so the slow
  # handle match isn't repeated by a separate COUNT query.
  def search_by_username
    solutions = Solution.where(id: matching_solution_ids).
      eager_load(:published_exercise_representation)
    solutions = sort_solutions(solutions).page(page).per(per)

    Kaminari.paginate_array(solutions.to_a, total_count: matching_solution_ids.size).
      page(page).per(per)
  end

  memoize
  def matching_solution_ids
    Solution.published.
      where(exercise_id: exercise.id, user_id: User.where_starts_with(:handle, criteria).select(:id)).
      joins(:published_exercise_representation).
      where(exercise_representations: { exercise_id: exercise.id }).
      reorder(:published_exercise_representation_id, :id).
      pluck(Arel.sql("DISTINCT ON (solutions.published_exercise_representation_id) solutions.id"))
  end

  def sort_solutions(solutions)
    case order
    when :newest
      solutions.order('solutions.id': :desc)
    when :oldest
      solutions.order('solutions.id': :asc)
    when :fewest_loc
      solutions.order(Arel.sql('solutions.num_loc ASC NULLS LAST'), 'solutions.id': :asc)
    when :highest_reputation
      # The shown author's reputation on this track. The join is on
      # (track_id, user_id), the user_tracks unique index, and only
      # solutions columns are selected, because user_tracks rows are wide.
      solutions.
        joins("LEFT JOIN user_tracks ON user_tracks.track_id = #{exercise.track_id.to_i} AND user_tracks.user_id = solutions.user_id").
        order(Arel.sql('COALESCE(user_tracks.reputation, 0) DESC'), 'solutions.id': :asc)
    else # :most_popular
      solutions.order('exercise_representations.num_published_solutions': :desc, 'exercise_representations.id': :asc)
    end
  end

  def sort!
    case order
    when :newest
      @representations = @representations.where.not(prestigious_solution_id: nil).
        order(prestigious_solution_id: :desc, id: :desc)
    when :oldest
      @representations = @representations.where.not(prestigious_solution_id: nil).
        order(prestigious_solution_id: :asc, id: :asc)
    when :fewest_loc
      # Representations with no line count (NULL) come last. The order matches
      # index_exercise_representations_published_fewest_loc.
      @representations = @representations.where.not(prestigious_solution_id: nil).
        order(Arel.sql('prestigious_solution_num_loc ASC NULLS LAST'), id: :asc)
    when :highest_reputation
      # The featured author's reputation on this track, with a NULL last. The
      # order matches index_exercise_representations_published_reputation.
      @representations = @representations.where.not(prestigious_solution_id: nil).
        order(Arel.sql('prestigious_solution_author_track_reputation DESC NULLS LAST'), id: :asc)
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
