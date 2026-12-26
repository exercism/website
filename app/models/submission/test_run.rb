class Submission::TestRun < ApplicationRecord
  extend Mandate::Memoize
  include HasToolingJob

  serialize :raw_results, coder: JSON

  belongs_to :track
  belongs_to :submission
  has_one :exercise, through: :submission

  scope :ops_successful, -> { where(ops_status: 200) }

  delegate :solution, to: :submission

  before_create do
    self.message = raw_results[:message] unless self.message
    self.output = raw_results[:output] unless self.output
    self.status = raw_results.fetch(:status, :error) unless self.status
    self.uuid = SecureRandom.uuid unless self.uuid

    if self.message.present? && self.message.bytesize > MESSAGE_MAX_LEN
      # The cut can split a multi-byte character, so scrub drops the broken half.
      self.message = self.message.byteslice(0, MESSAGE_MAX_LEN - 1).scrub('')
    end

    # A test runner's results can contain null bytes (for example from a
    # student's output), which can't be saved into the database.
    self.message = self.message.delete("\0") if self.message
    self.output = self.output.delete("\0") if self.output

    self.ops_status = 400 if ops_success? && !raw_results[:status]

    self.git_sha = submission.git_sha if self.git_sha.blank?

    self.git_important_files_hash = determine_git_important_files_hash if self.git_important_files_hash.blank?
  end

  before_validation on: :create do
    self.track = submission.track unless track
  end

  def self.for!(submission)
    where(submission:).last
  end

  def status = super.try(&:to_sym)
  def ops_success? = ops_status == 200
  def timed_out? = ops_status == 408
  def ops_errored? = !ops_success?
  def passed? = status == :pass
  def errored? = status == :error
  def failed? = status == :fail

  memoize
  def features
    unless raw_results.key?(:features)
      return { tests: FEATURES_BY_VERSION[Array(raw_results[:version]).first.to_i.clamp(1, 3)], programs: [] }
    end

    groups = raw_results[:features].is_a?(Hash) ? raw_results[:features] : {}
    FEATURE_GROUPS.index_with { |group| Array(groups[group]).grep(String).map(&:to_sym) }
  end

  memoize
  def test_results
    raw_results[:tests].to_a.map do |test|
      TestResult.new(HashWithIndifferentAccess.new(test))
    end
  end

  def broadcast!
    Submission::TestRunsChannel.broadcast!(self)
  end

  private
  # Runs queued at the exercise's sha are given their hash by their tooling
  # job. For any other run, a submission or exercise can hold a hash that was
  # kept from an earlier commit, so we take the hash from whichever of them
  # this run's sha belongs to. We only work it out from the files for a run
  # against some other sha.
  def determine_git_important_files_hash
    return submission.git_important_files_hash if git_sha == submission.git_sha
    return exercise.git_important_files_hash if git_sha == exercise.git_sha

    Git::GenerateHashForImportantExerciseFiles.(exercise, git_sha:)
  end

  def raw_results
    HashWithIndifferentAccess.new(super)
  end

  class TestResult
    include Mandate

    initialize_with :test

    def to_h
      {
        name: test[:name].to_s,
        status: Array(test[:status]).first.try(:to_sym),
        test_code: test[:test_code],
        message: Array(test[:message]).first,
        message_html: Ansi::RenderHTML.(Array(test[:message]).first),
        expected: test[:expected],
        output: Array(test[:output]).first,
        output_html: Ansi::RenderHTML.(Array(test[:output]).first),
        task_id: test[:task_id]&.to_i
      }
    end

    def to_json(*_args) = to_h.to_json

    def as_json(*_args) = to_h
  end

  FEATURES_BY_VERSION = {
    1 => [],
    2 => %i[results_per_test],
    3 => %i[results_per_test task_ids]
  }.freeze

  FEATURE_GROUPS = %i[tests programs].freeze

  MESSAGE_MAX_LEN = 65_536
  private_constant :TestResult, :FEATURES_BY_VERSION, :FEATURE_GROUPS, :MESSAGE_MAX_LEN
end
