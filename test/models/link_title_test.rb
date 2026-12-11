require "test_helper"

class LinkTitleTest < ActiveSupport::TestCase
  test "exercism_url?" do
    assert LinkTitle.exercism_url?("https://exercism.org/tracks")
    assert LinkTitle.exercism_url?("https://forum.exercism.org/t/x/1")
    assert LinkTitle.exercism_url?(Exercism::Routes.root_url)
    refute LinkTitle.exercism_url?("https://notexercism.org/")
    refute LinkTitle.exercism_url?("not a url")
  end

  test "fetchable?" do
    assert LinkTitle.fetchable?("https://example.com/a")
    assert LinkTitle.fetchable?("http://example.com/a")
    refute LinkTitle.fetchable?("https://exercism.org/a")
    refute LinkTitle.fetchable?("mailto:a@example.com")
    refute LinkTitle.fetchable?("https://example.com/#{'a' * LinkTitle::MAX_URL_LENGTH}")
  end
end
