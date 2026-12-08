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

  # Test runners can report compiler and interpreter warnings in an optional
  # top-level "warnings" key, and a linter's findings in "lints". Both have the
  # same fields: a message, and optionally a file and start and end positions.
  # Results from the student's browser arrive here too, so we skip malformed
  # entries and only build the first MAX_FINDINGS of each.
  memoize
  def warnings = findings(:warnings)

  memoize
  def num_warnings = num_findings(:warnings)

  def has_warnings? = warnings.present?

  memoize
  def lints = findings(:lints)

  memoize
  def num_lints = num_findings(:lints)

  def has_lints? = lints.present?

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

  def findings(key)
    raw_findings(key).lazy.
      select { |finding| valid_finding?(finding) }.
      map { |finding| normalize_finding(finding) }.
      first(MAX_FINDINGS)
  end

  def num_findings(key) = raw_findings(key).count { |finding| valid_finding?(finding) }

  def raw_findings(key)
    raw_results[key].is_a?(Array) ? raw_results[key] : []
  end

  def valid_finding?(finding)
    finding.is_a?(Hash) && finding[:message].is_a?(String) && finding[:message].present?
  end

  def normalize_finding(finding)
    {
      message: finding[:message].truncate(MAX_FINDING_MESSAGE_LEN),
      file: finding[:file].is_a?(String) ? finding[:file].truncate(MAX_FINDING_FILE_LEN).presence : nil,
      start_line: position(finding[:start_line]),
      start_column: position(finding[:start_column]),
      end_line: position(finding[:end_line]),
      end_column: position(finding[:end_column])
    }
  end

  def position(value) = value.is_a?(Integer) && value.positive? ? value : nil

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
  MAX_FINDINGS = 20
  MAX_FINDING_MESSAGE_LEN = 10_000
  MAX_FINDING_FILE_LEN = 500
  private_constant :TestResult, :MESSAGE_MAX_LEN, :MAX_FINDING_MESSAGE_LEN, :MAX_FINDING_FILE_LEN
end
