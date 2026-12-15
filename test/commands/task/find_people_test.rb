require "test_helper"

class Task::FindPeopleTest < ActiveSupport::TestCase
  test "finds people by handle and by GitHub username" do
    by_handle = create :user, handle: "Alice"
    by_github = create :user
    by_github.data.update!(github_username: "bob-gh")

    people = Task::FindPeople.([{ handle: "alice" }, { github_username: "BOB-gh" }, { handle: "Alice" }])

    assert_equal_arrays [by_handle, by_github], people
  end

  test "names everyone it can't find" do
    create :user, handle: "alice"

    error = assert_raises(Task::UnknownPeopleError) do
      Task::FindPeople.([{ handle: "alice" }, { handle: "nobody" }, { github_username: "ghost-gh" }])
    end

    assert_equal %w[nobody ghost-gh], error.names
  end
end
