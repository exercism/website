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
    self.version = Array(raw_results[:version]).first.to_i
    self.message = raw_results[:message] unless self.message
    self.output = raw_results[:output] unless self.output
    self.status = raw_results.fetch(:status, :error) unless self.status
    self.uuid = SecureRandom.uuid unless self.uuid

    self.message = self.message.byteslice(0, MESSAGE_MAX_LEN - 1) if self.message.present? && self.message.bytesize > MESSAGE_MAX_LEN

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
  def test_results
    raw_results[:tests].to_a.map do |test|
      TestResult.new(HashWithIndifferentAccess.new(test))
    end
  end

  # Test runners can report warnings (such as compiler warnings) in an optional top-level
  # "warnings" key. Each warning needs a message, and can give a file, line
  # and column. Results from the student's browser arrive here too, so we
  # skip malformed entries and only build the first MAX_WARNINGS.
  memoize
  def warnings
    raw_warnings.lazy.
      select { |warning| valid_warning?(warning) }.
      map { |warning| normalize_warning(warning) }.
      first(MAX_WARNINGS)
  end

  memoize
  def num_warnings = raw_warnings.count { |warning| valid_warning?(warning) }

  def has_warnings? = warnings.present?

  def broadcast!
    Submission::TestRunsChannel.broadcast!(self)
  end

  private
  # A submission or exercise can hold a hash that was kept from an earlier
  # commit, so we take the hash from whichever of them this run's sha belongs
  # to. We only work it out from the files for a run against some other sha
  # (for example a head run that finishes after the exercise has moved on).
  def determine_git_important_files_hash
    return submission.git_important_files_hash if git_sha == submission.git_sha
    return exercise.git_important_files_hash if git_sha == exercise.git_sha

    Git::GenerateHashForImportantExerciseFiles.(exercise, git_sha:)
  end

  def raw_results
    HashWithIndifferentAccess.new(super)
  end

  def raw_warnings
    raw_results[:warnings].is_a?(Array) ? raw_results[:warnings] : []
  end

  def valid_warning?(warning)
    warning.is_a?(Hash) && warning[:message].is_a?(String) && warning[:message].present?
  end

  def normalize_warning(warning)
    {
      message: warning[:message].truncate(MAX_WARNING_MESSAGE_LEN),
      file: warning[:file].is_a?(String) ? warning[:file].truncate(MAX_WARNING_FILE_LEN).presence : nil,
      line: warning[:line].is_a?(Integer) && warning[:line].positive? ? warning[:line] : nil,
      column: warning[:column].is_a?(Integer) && warning[:column].positive? ? warning[:column] : nil
    }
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

  MESSAGE_MAX_LEN = 65_536
  MAX_WARNINGS = 20
  MAX_WARNING_MESSAGE_LEN = 10_000
  MAX_WARNING_FILE_LEN = 500
  private_constant :TestResult, :MESSAGE_MAX_LEN, :MAX_WARNING_MESSAGE_LEN, :MAX_WARNING_FILE_LEN
end
