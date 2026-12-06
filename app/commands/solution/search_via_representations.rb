class Solution::SearchViaRepresentations
  include Mandate

  DEFAULT_PAGE = 1
  DEFAULT_PER = 24

  def self.default_per
    DEFAULT_PER
  end

  def initialize(exercise, page: nil, per: nil, order: nil)
    @exercise = exercise
    @page = page.present? && page.to_i.positive? ? page.to_i : DEFAULT_PAGE
    @per = per.present? && per.to_i.positive? ? per.to_i : self.class.default_per
    @order = order&.to_sym || :most_popular
  end

  def call
    @representations = exercise.representations.where('num_published_solutions > 0')

    sort!
    paginate!

    @representations = @representations.includes(:prestigious_solution).page(page).per(per)

    Kaminari.paginate_array(@representations.map(&:prestigious_solution).compact, total_count: @representations.total_count).
      page(page).per(per)
  end

  private
  attr_reader :exercise, :per, :page, :order

  def sort!
    case order
    when :newest
      @representations = @representations.joins(:prestigious_solution).order('solutions.id': :desc)
    when :oldest
      @representations = @representations.joins(:prestigious_solution).order('solutions.id': :asc)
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
