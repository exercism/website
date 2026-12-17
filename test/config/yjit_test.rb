require "test_helper"

class YjitTest < ActiveSupport::TestCase
  test "YJIT is on in CI" do
    skip unless ENV["EXERCISM_CI"].present?

    assert RubyVM::YJIT.enabled?
  end
end
