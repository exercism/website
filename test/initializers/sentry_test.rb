require "test_helper"

class SentryActiveStorageFilterTest < ActiveSupport::TestCase
  test "discards RecordNotFound from ActiveStorage paths" do
    event = mock_sentry_event(url: "https://exercism.org/rails/active_storage/representations/redirect/abc123/variant/avatar.jpg")
    hint = { exception: ActiveRecord::RecordNotFound.new }

    result = SENTRY_ACTIVE_STORAGE_FILTER.(event, hint)
    assert_nil result
  end

  test "allows RecordNotFound from non-ActiveStorage paths" do
    event = mock_sentry_event(url: "https://exercism.org/tracks/ruby")
    hint = { exception: ActiveRecord::RecordNotFound.new }

    result = SENTRY_ACTIVE_STORAGE_FILTER.(event, hint)
    assert_equal event, result
  end

  test "allows other errors from ActiveStorage paths" do
    event = stub
    hint = { exception: StandardError.new }

    result = SENTRY_ACTIVE_STORAGE_FILTER.(event, hint)
    assert_equal event, result
  end

  test "handles events with no exception in hint" do
    event = stub
    hint = {}

    result = SENTRY_ACTIVE_STORAGE_FILTER.(event, hint)
    assert_equal event, result
  end

  private
  def mock_sentry_event(url:)
    request = stub(url: url)
    stub(request: request)
  end
end

class SentryAdhocScriptFilterTest < ActiveSupport::TestCase
  test "discards errors raised from a script in /tmp" do
    exception = NoMethodError.new
    exception.set_backtrace(["/tmp/plans2.rb:25:in '<main>'", "bin/rails:4:in '<main>'"])

    assert_nil SENTRY_ADHOC_SCRIPT_FILTER.(stub, { exception: })
  end

  test "allows errors from the app" do
    event = stub
    exception = NoMethodError.new
    exception.set_backtrace(["/opt/exercism/website/app/commands/user/destroy.rb:10:in 'call'"])

    assert_equal event, SENTRY_ADHOC_SCRIPT_FILTER.(event, { exception: })
  end

  test "handles events with no exception in hint" do
    event = stub

    assert_equal event, SENTRY_ADHOC_SCRIPT_FILTER.(event, {})
  end
end
