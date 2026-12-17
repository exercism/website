require "test_helper"

class Forum::RetrieveThreadLocalesTest < ActiveSupport::TestCase
  test "names every thread locale, ordered by name" do
    locales = Forum::RetrieveThreadLocales.()

    assert_equal Forum::THREAD_LOCALES.sort, locales.pluck(:code).sort
    assert_equal locales.pluck(:name).sort_by(&:downcase), locales.pluck(:name)
    assert_includes locales, { code: "de", name: "Deutsch (German)" }
  end
end
