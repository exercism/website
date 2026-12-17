ENV['RAILS_ENV'] ||= 'test'

require_relative '../config/environment'
require 'rails/test_help'
require 'mocha/minitest'
require 'minitest/pride'
require 'webmock/minitest'
require 'minitest/retry'
require 'inertia_rails/minitest'
require_relative './helpers/turbo_assertions_helper'
require 'generate_js_config'

# We need to write the manifest.json and env.json files as the
# javascript:build rake task that is called below depends on it
GenerateJSConfig.generate!

# We need to build our JS and CSS before running tests
# In CI, this happens through the test:prepare rake task
# but locally when running single tests, we might need this intead
`bundle exec rake css:build` unless File.exist?(Rails.root / '.built-assets' / 'website.css')
`bundle exec rake javascript:build` unless File.exist?(Rails.root / '.built-assets' / 'test.js')
`bin/vite build` unless File.exist?(Rails.root / 'public' / 'assets' / 'vite-test' / '.vite' / 'manifest.json')

# Handle flakey tests in CI
Minitest::Retry.use!(retry_count: 3) if ENV["EXERCISM_CI"]

# In CI, record how long each test file takes so that the next run
# can split files into batches of roughly equal duration
if ENV["TEST_TIMINGS_FILE"]
  module Minitest
    class TimingsReporter < AbstractReporter
      def initialize
        super
        @timings = Hash.new(0)
      end

      # A test written by a macro in a base class (such as
      # API::BaseTestCase.guard_incorrect_token!) has its source_location in the
      # base class's file, which the split never sees, so its time goes to the
      # file that defines its class.
      def record(result)
        path = result.source_location.first
        path = Object.const_source_location(result.klass)&.first || path unless path.end_with?("_test.rb")
        @timings[relative(path)] += result.time
      end

      # A test file with no tests in it still gets an entry (of 0), so that
      # the split doesn't assume it takes the median time.
      def report
        Minitest::Runnable.runnables.each do |klass|
          path = klass.name && Object.const_source_location(klass.name)&.first
          file = path && relative(path)
          @timings[file] += 0 if file&.start_with?("test/") && file.end_with?("_test.rb")
        end

        File.write(ENV.fetch("TEST_TIMINGS_FILE"), @timings.transform_values { |t| t.round(2) }.to_json)
      end

      private
      def relative(path) = Pathname.new(path).relative_path_from(Rails.root).to_s
    end

    def self.plugin_timings_init(_options) = reporter << TimingsReporter.new
  end
  Minitest.extensions << "timings"
end

# Every key a test run writes to Redis goes under the run's namespace (see
# lib/test_suffix.rb), so reset_redis! can clear it without touching
# development's keys or another run's. Each client is built once, because
# tests set expectations on it.
require 'redis/namespace'

module Exercism
  NAMESPACED_REDIS_CLIENTS = {} # rubocop:disable Style/MutableConstant

  class << self
    %i[redis_tooling_client redis_git_cache_client redis_cache_client].each do |name|
      client = instance_method(name)
      define_method(name) do
        NAMESPACED_REDIS_CLIENTS[name] ||= Redis::Namespace.new(TestSuffix.redis_namespace, redis: client.bind_call(self))
      end
    end
  end
end

# Configure mocha to be safe
Mocha.configure do |c|
  c.stubbing_method_unnecessarily = :prevent
  c.stubbing_non_existent_method = :prevent
  c.stubbing_non_public_method = :prevent
end

# Tests run with the forum and messages open, as they will be once they
# launch. A test can close one with close_forum! or close_messages!. The
# columns default to off, so this sets the default for the row that
# Site::Settings.instance creates.
Site::Settings.attribute :forum_enabled, :boolean, default: true
Site::Settings.attribute :messages_enabled, :boolean, default: true

# The app treats the user with User::SYSTEM_USER_ID (1) as the system user,
# which never receives reputation, notifications and so on. On a fresh test
# database (as in CI), the first user built by a factory would get id 1 and
# silently become the system user. We start the ids after it so that only
# `create :user, :system` creates the system user.
def start_user_ids_after_system_user!
  ActiveRecord::Base.connection.execute(
    "SELECT setval(pg_get_serial_sequence('users', 'id'), #{User::SYSTEM_USER_ID + 1}, false)"
  )
end
start_user_ids_after_system_user!

# Require the support helper files
Dir.foreach(Rails.root / "test" / "support") do |path|
  next if path.starts_with?('.')

  require Rails.root / "test" / "support" / path
end

# This "fixes" reload in Madnate.
# TODO: (Optional) Move this into Mandate
module ActiveRecord
  class Base
    def reload(*args)
      super
      @__mandate_memoized_results = {}

      self
    end
  end
end

class Hash
  def to_obj = JSON.parse(to_json, object_class: OpenStruct)
end

module TestHelpers
  extend ActionView::Helpers::AssetUrlHelper

  def self.git_repo_url(slug) = Git::Repository.url_for(slug.to_s)

  def self.download_dir = Rails.root / 'tmp' / 'downloads'
  def self.download_filepath(filename) = File.join(download_dir, filename)
end

class ActiveSupport::TimeWithZone
  def ==(other)
    to_i == other.to_i
  end
end

if ENV["EXERCISM_CI"]
  WebMock.disable_net_connect!(
    allow: [
      # It would be nice not to need this but Chrome
      # uses lots of ports on localhost for thesystem tests
      "127.0.0.1",
      "chromedriver.storage.googleapis.com",
      "127.0.0.1:#{ENV['AWS_PORT']}"
    ]
  )
else
  WebMock.disable_net_connect!(
    allow: [
      # It would be nice not to need this but Chrome
      # uses lots of ports on localhost for thesystem tests
      "127.0.0.1",
      "chromedriver.storage.googleapis.com",
      "localhost:3040",
      "aws"
    ]
  )
end

class ActionMailer::TestCase
  def assert_email(email, to, subject, fixture, bulk: false) # rubocop:disable Lint/UnusedMethodArgument
    # Test email can send ok
    assert_emails 1 do
      email.deliver_now
    end

    tld = "org" # bulk ? "io" : "org"
    from = "hello@mail.exercism.#{tld}"

    # Test the body of the sent email contains what we expect it to
    assert_equal [from], email.from
    assert_equal [to], email.to
    assert_equal subject, email.subject
    read_fixture(fixture).each do |text|
      assert_includes email.html_part.body.to_s, text.strip
    end
  end
end

class ActiveSupport::TestCase
  include FactoryBot::Syntax::Methods
  include ActiveJob::TestHelper
  include ModerationHelpers

  # Locally, tests run in 8 worker processes. CI runs each batch in 4, one
  # for each CPU on a GitHub runner. PARALLEL_WORKERS overrides both, for
  # example PARALLEL_WORKERS=1 to run everything in one process.
  parallelize(workers: ENV["EXERCISM_CI"] ? 4 : 8)

  # Each worker gets its own database (created by Rails from db/schema.rb),
  # Redis namespace, git cache and S3 key prefix, so workers can't see each
  # other's data.
  parallelize_setup do |worker|
    TestSuffix.worker = worker
    Exercism::NAMESPACED_REDIS_CLIENTS.clear
    start_user_ids_after_system_user!
  end

  setup do
    reset_redis!
    reset_rack_attack!

    # The test cache store is an in-memory one that outlives each test, so
    # anything cached in one test leaks into the next. Nothing rolls it back
    # the way the transactional fixtures roll back the database.
    Rails.cache.clear
    Icons::RetrieveManifest.reset!

    # Every controller request overwrites this global, so reset it per test.
    Exercism.request_context = { country_code: 'US', coordinates: [37.751, -97.822] }

    # Jev is an outside API, so every test gets an answer that flags nothing unless it stubs its own.
    stub_jev_scores!(spam: 0.0, abuse: 0.0, inappropriate: 0.0, offtopic: 0.0)

    # We do it like this (rather than stub/unstub) so that we
    # can have this method globally without disabling mocha's
    # protections against unstubbing unecessary methods.
    return if @__skip_stubbing_rest_client__

    RestClient.define_method(:post) {}
    Bullet.start_request
  end

  teardown do
    remove_s3_icons_manifest!

    Bullet.perform_out_of_channel_notifications if Bullet.notification?
    Bullet.end_request
  end

  # Create a few models and return a random one.
  # Use this method to guarantee that a method isn't
  # working because it's accessing the first or last
  # object created or stored in the db
  def random_of_many(model, params = {}, num: 3)
    Array(num).map { create(model, params) }.sample
  end

  # I18n.config.available_locales falls back to whatever locales the *backend*
  # happens to hold translations for, so reading it back is not a safe way to
  # remember the pin: a test that stores translations for an unserved locale
  # would leave that locale "served" for every test that followed. The pin the
  # app sets in config/application.rb is the thing to restore.
  def with_available_locales(*locales)
    available = [I18n.default_locale, *locales.map(&:to_sym)].uniq

    I18n.stubs(available_locales: available)
    I18n.config.available_locales = available
    yield
  ensure
    I18n.config.available_locales = Rails.application.config.i18n.available_locales
    I18n.unstub(:available_locales)

    # I18n only stores translations for available locales, so a reload inside the
    # block (with_published_translations does one) leaves the backend without
    # every other served locale. Reloading here brings them all back.
    I18n.reload!
  end

  # e.g. with_published_translations(hu: { backend: { greeting: "Szia" } })
  def with_published_translations(catalogs)
    Dir.mktmpdir do |dir|
      TranslationRepo.stubs(root: Pathname.new(dir) / "i18n")

      begin
        catalogs.each do |locale, kinds|
          kinds.each { |kind, tree| publish_translation_catalog!(locale, kind, tree) }
        end
        commit_translations!
        I18n.reload!

        yield
      ensure
        TranslationRepo.expire!
        TranslationRepo.unstub(:root)
        I18n.reload!
      end
    end
  end

  # Call inside with_published_translations
  def publish_translation_catalog!(locale, kind, tree)
    write_translation!(TranslationRepo.root / "locales" / locale.to_s / "website" / "#{kind}.json", tree.to_json)
  end

  # Call inside with_published_translations
  def publish_translated_metadata!(locale, repo_name, catalog)
    write_translation!(TranslationRepo.metadata_path(locale, repo_name), catalog.to_json)
  end

  # Call inside with_published_translations
  def publish_translated_content!(locale, repo, commit, path, text)
    blob_id = repo.find_file_oid(commit, path)
    write_translation!(TranslationRepo.content_path(locale, blob_id, File.extname(path)), text)
  end

  def write_translation!(file, text)
    FileUtils.mkdir_p(file.dirname)
    File.write(file, text)
    commit_translations!
  end

  # Like with_published_translations, but backed by a real git checkout
  def with_git_translations_checkout
    Dir.mktmpdir do |dir|
      root = Pathname.new(dir) / "i18n"
      FileUtils.mkdir_p(root)
      TranslationRepo.stubs(root:)

      begin
        git_translations!("init", "--initial-branch=main")
        git_translations!("config", "user.email", "test@exercism.org")
        git_translations!("config", "user.name", "Test")
        git_translations!("config", "commit.gpgsign", "false")
        commit_git_translations!
        I18n.reload!

        yield
      ensure
        TranslationRepo.expire!
        TranslationRepo.unstub(:root)
        I18n.reload!
      end
    end
  end

  # Call inside with_git_translations_checkout
  def write_git_translation!(path, text)
    file = TranslationRepo.root / path
    FileUtils.mkdir_p(file.dirname)
    File.write(file, text)
    commit_git_translations!
  end

  # Call inside with_git_translations_checkout
  def commit_git_translations!
    git_translations!("add", "--all")
    git_translations!("commit", "--allow-empty", "--message", "translations")
    TranslationRepo.expire!
    TranslationRepo.version
  end

  def git_translations!(*args)
    output, status = Open3.capture2e("git", *args, chdir: TranslationRepo.root.to_s)
    raise "git #{args.first} failed: #{output}" unless status.success?

    output
  end

  def commit_translations!(sha = SecureRandom.hex(20))
    git = TranslationRepo.root / ".git"
    FileUtils.mkdir_p(git / "refs" / "heads")
    File.write(git / "HEAD", "ref: refs/heads/main\n")
    File.write(git / "refs" / "heads" / "main", "#{sha}\n")
    TranslationRepo.expire!
    sha
  end

  def travel_monotonic(seconds)
    now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    Process.stubs(:clock_gettime).with(Process::CLOCK_MONOTONIC).returns(now + seconds)
    yield
  ensure
    Process.unstub(:clock_gettime)
  end

  def assert_equal_structs(expected, actual)
    assert_equal(JSON.parse(expected.to_json, object_class: OpenStruct), actual)
  end

  def assert_equal_arrays(expected, actual, msg = nil)
    # Records are sorted by id so that STI subclasses (which can't be compared with each other) work too.
    sort_key = ->(item) { item.is_a?(ActiveRecord::Base) ? item.id : item }
    assert_equal(expected.to_ary.sort_by(&sort_key), actual.to_ary.sort_by(&sort_key), msg)
  end

  def assert_idempotent_command(&cmd)
    obj_1 = cmd.yield
    obj_2 = cmd.yield
    if obj_1.nil?
      assert_nil obj_2
    else
      assert_equal obj_1, obj_2
    end
  end

  def assert_html_equal(expected, actual)
    expected.gsub!(/^\s+/, '')
    expected.gsub!(/\s+$/, '')
    expected.delete!("\n")
    assert_equal(expected, actual)
  end

  def reset_redis!
    [Exercism.redis_tooling_client, Exercism.redis_git_cache_client, Exercism.redis_cache_client].each do |redis|
      redis.scan_each(match: "*", count: 1000).each_slice(1000) { |keys| redis.del(*keys) }
    end
  end

  def reset_rack_attack!
    Rack::Attack.reset!
  end

  ###################
  # Tooling Helpers #
  ###################
  def stub_rosetta!(outputs)
    stub_request(:post, Exercism.config.rosetta_url).to_return(status: 200, body: outputs.to_json)
  end

  def create_test_runner_job!(submission, execution_status: nil, results: nil, git_sha: nil)
    results ? execution_output = { "results.json" => results.to_json } : execution_output = nil
    create_tooling_job!(
      submission,
      :test_runner,
      execution_status:,
      execution_output:,
      source: {
        'exercise_git_sha' => git_sha || submission.git_sha
      }
    )
  end

  def create_representer_job!(submission, execution_status: nil, ast: nil, mapping: nil, metadata: nil, reason: nil, git_sha: nil)
    execution_output = {
      "representation.txt" => ast,
      "representation.json" => metadata&.to_json,
      "mapping.json" => mapping&.to_json
    }
    create_tooling_job!(
      submission,
      :representer,
      execution_status:,
      execution_output:,
      context: { reason: },
      source: {
        'exercise_git_sha' => git_sha || submission.git_sha
      }
    )
  end

  def create_analyzer_job!(submission, execution_status: nil, data: nil, tags_data: nil)
    execution_output = {
      "analysis.json" => data&.to_json,
      "tags.json" => tags_data&.to_json
    }
    create_tooling_job!(
      submission,
      :analyzer,
      execution_status:,
      execution_output:
    )
  end

  def create_tooling_job!(submission, type, params = {})
    Exercism::ToolingJob.create!(
      SecureRandom.base64(8), # We don't override this anywhere
      type,
      submission.uuid,
      "opt/efs/somepath",
      submission.track.slug,
      submission.exercise.slug,
      **params
    )
  end

  # The icons bucket and its manifest live in production. Tests that care about
  # icon urls create the bucket in LocalStack and upload their own manifest.
  # Everything else gets a NoSuchBucket, which the command treats as "assume
  # every icon exists" and so leaves urls untouched.
  def setup_s3_icons_manifest!(paths)
    @__uploaded_s3_icons_manifest__ = true

    begin
      Exercism.s3_client.create_bucket(bucket: Exercism.config.aws_icons_bucket)
    rescue Aws::S3::Errors::BucketAlreadyOwnedByYou, Aws::S3::Errors::BucketAlreadyExists
      # Already there from a previous test
    end

    upload_to_s3(Exercism.config.aws_icons_bucket, ICONS_MANIFEST_KEY, paths.to_json)
  end

  # S3 isn't rolled back between tests the way the database is, so a manifest
  # left behind would change icon urls in every test that ran after it.
  def remove_s3_icons_manifest!
    return unless @__uploaded_s3_icons_manifest__

    Exercism.s3_client.delete_object(bucket: Exercism.config.aws_icons_bucket, key: ICONS_MANIFEST_KEY)
    @__uploaded_s3_icons_manifest__ = false
  end

  ICONS_MANIFEST_KEY = "manifest.json".freeze

  # The cache bucket is created by terraform in production. Locally the
  # config key doesn't exist, so tests set it and create the bucket in
  # LocalStack on demand.
  def setup_s3_cache_bucket!
    Exercism.config.aws_cache_bucket = "exercism-cache"
    Exercism.s3_client.create_bucket(bucket: Exercism.config.aws_cache_bucket)
  rescue Aws::S3::Errors::BucketAlreadyOwnedByYou, Aws::S3::Errors::BucketAlreadyExists
    # Already there from a previous test
  end

  def upload_to_s3(bucket, key, body) # rubocop:disable Naming/VariableNumber
    Exercism.s3_client.put_object(
      bucket:,
      key:,
      body:,
      acl: 'private'
    )
  end

  def download_s3_file(bucket, key)
    Exercism.s3_client.get_object(
      bucket:,
      key:
    ).body.read
  end

  def perform_enqueued_jobs_until_empty
    loop do
      perform_enqueued_jobs
      break if queue_adapter.enqueued_jobs.size.zero?
    end

    assert_no_enqueued_jobs
  end

  # Released notifications activate after User::Notification::Activate::DELAY. This runs just
  # those activations, and leaves the emails they schedule waiting.
  def perform_notification_activations
    activation = ->(job) { job[:args].first == User::Notification::Activate.name }
    travel(User::Notification::Activate::DELAY) { perform_enqueued_jobs(only: activation) }
  end

  # Fragment caching is off across the suite, so a `cache` block in a view just
  # yields and its cached branch never runs. Wrap an assertion in this to
  # exercise the real thing.
  def with_caching
    original = ActionController::Base.perform_caching
    ActionController::Base.perform_caching = true
    yield
  ensure
    ActionController::Base.perform_caching = original
  end

  def generate_reputation_periods!
    # We use reputation periods for the calculation
    # This command should generate them all.
    User::ReputationToken.all.find_each { |t| User::ReputationPeriod::MarkForToken.(t) }
    User::ReputationPeriod::Sweep.()
  end

  ###############
  # N+1 Helpers #
  ###############
  def create_np1_data(mentor: nil)
    mentor ||= create :user

    2.times do
      user = create :user
      create(:user_profile, user:)

      # Reputation things
      create(:user_reputation_token, user:)

      # Relationships
      create :mentor_student_relationship, mentor:, student: user

      3.times do
        track = create :track, :random_slug
        exercise = create(:practice_exercise, track:)
        create(:user_track, track:, user:)

        # Submission things
        solution = create(:practice_solution, exercise:, user:)

        3.times do
          ast_digest = SecureRandom.uuid
          submission = create(:submission, solution:)
          create(:submission_representation, submission:, ast_digest:)
          create(:exercise_representation, exercise:, ast_digest:)
          create(:iteration, solution:)
          create :solution_comment, solution:
        end

        # Mentor things
        create(:user_track_mentorship, user: mentor, track:)
        create(:mentor_request, solution:)
        create :mentor_discussion, solution:
      end
    end
  end

  def assert_user_data_cache_reset(user, key, expected, &block)
    assert_nil user.data.reload.cache[key.to_s]

    perform_enqueued_jobs(&block)

    assert_equal expected, user.data.reload.cache[key.to_s]
  end

  def close_forum! = Site::Settings.instance.update!(forum_enabled: false)
  def close_messages! = Site::Settings.instance.update!(messages_enabled: false)

  def reset_user_cache(user)
    user.data.reload.update!(cache: nil)
    user.reload
  end
end

class ActionView::TestCase
  include Devise::Test::ControllerHelpers

  def sign_in!(user = nil)
    @current_user = user || create(:user)
    @current_user.auth_tokens.create! unless @current_user.auth_tokens.exists?

    @current_user.confirm
    sign_in @current_user
  end
end

class ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include TurboAssertionsHelper

  setup do
    host! URI(Rails.application.routes.default_url_options[:host]).host
  end

  def sign_in!(user = nil)
    @current_user = user || create(:user)
    @current_user.auth_tokens.create! unless @current_user.auth_tokens.exists?

    @current_user.confirm
    sign_in @current_user
  end

  # As we only use #page- prefix on ids for pages
  # this is a safe way of checking we've been positioned
  # on the right page during tests
  def assert_page(page)
    assert_includes @response.body, "<div id='page-#{page}'>"
  end

  def assert_rendered_404
    # TODO: (optional) Why doesn't this work?
    # assert_template file: "#{Rails.root}/public/404.html"
    assert_includes response.body, "Page not found"
  end
end

ActionDispatch::IntegrationTest.register_encoder :js,
  param_encoder: ->(params) { params },
  response_parser: ->(body) { body }
