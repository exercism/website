class Solution::SearchUserSolutions
  include Mandate

  DEFAULT_PAGE = 1
  DEFAULT_PER = 24

  def self.default_per
    DEFAULT_PER
  end

  def initialize(user, page: nil, per: nil, order: nil,
                 criteria: nil, track_slug: nil, status: nil, mentoring_status: nil,
                 sync_status: nil, tests_status: nil, head_tests_status: nil)
    @user = user
    @criteria = criteria
    @track_slug = track_slug
    @status = status
    @mentoring_status = mentoring_status
    @sync_status = sync_status&.to_sym
    @tests_status = tests_status
    @head_tests_status = head_tests_status
    @page = page.present? && page.to_i.positive? ? page.to_i : DEFAULT_PAGE
    @per = per.present? && per.to_i.positive? ? per.to_i : self.class.default_per
    @order = order&.to_sym
  end

  def call
    @solutions = user.solutions
    filter_criteria!
    filter_track!
    filter_status!
    filter_mentoring_status!
    filter_sync_status!
    filter_tests_status!
    filter_head_tests_status!
    sort!

    @solutions.page(page).per(per)
  end

  private
  attr_reader :user, :criteria, :track_slug, :status, :mentoring_status, :sync_status, :tests_status, :head_tests_status,
    :per, :page, :order

  def filter_criteria!
    return if criteria.blank?

    @solutions = @solutions.where(exercise_id: exercise_ids_matching_criteria)
  end

  # Translated exercise titles aren't in the database, so the user's exercises
  # are matched in Ruby, against the title they see as well as the English one.
  def exercise_ids_matching_criteria
    words = criteria.split.map(&:downcase)

    Exercise.where(id: user.solutions.select(:exercise_id)).includes(:track).select do |exercise|
      names = [exercise.title, exercise[:title], exercise.track.title].map(&:downcase)
      words.all? { |word| names.any? { |name| name.include?(word) } }
    end.map(&:id)
  end

  def filter_track!
    return if track_slug.blank?

    @solutions = @solutions.joins(exercise: :track).
      where('tracks.slug': track_slug)
  end

  def filter_status!
    return if status.blank?

    @solutions = @solutions.where(status:)
  end

  def filter_mentoring_status!
    return if mentoring_status.blank?

    @solutions = @solutions.where(mentoring_status:)
  end

  def filter_tests_status!
    return if tests_status.blank?

    @solutions = @solutions.joins(published_iteration: :submission).where('submissions.tests_status': to_terms(tests_status))
  end

  def filter_head_tests_status!
    return if head_tests_status.blank?

    @solutions = @solutions.where(published_iteration_head_tests_status: to_terms(head_tests_status))
  end

  def filter_sync_status!
    case sync_status
    when :up_to_date
      @solutions = @solutions.joins(:exercise).
        where('solutions.git_important_files_hash = exercises.git_important_files_hash')
    when :out_of_date
      @solutions = @solutions.joins(:exercise).
        where.not('solutions.git_important_files_hash = exercises.git_important_files_hash')
    end
  end

  # The journey filters can pass several statuses as one space-separated string.
  def to_terms(value)
    return value.split if value.is_a?(String)

    [value].flatten
  end

  def sort!
    case order
    when :newest_first
      @solutions = @solutions.order(id: :desc)
    when :oldest_first
      @solutions = @solutions.order(id: :asc)
    else # :most_starred
      @solutions = @solutions.order(num_stars: :desc, id: :desc)
    end
  end
end
