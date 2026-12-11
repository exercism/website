require "test_helper"

class Forum::Thread::ParseSearchDateTest < ActiveSupport::TestCase
  test "reads YYYY-MM-DD" do
    assert_equal Date.new(2026, 12, 5), Forum::Thread::ParseSearchDate.(" 2026-12-05 ")
  end

  test "gives nil for anything else" do
    ["", nil, "yesterday", "2026-13-45", "2026-2-5", "05/12/2026", "2026-12-05T10:00:00Z"].each do |value|
      assert_nil Forum::Thread::ParseSearchDate.(value), value.inspect
    end
  end
end
