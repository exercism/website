require "test_helper"

class Forum::Thread::ParseSearchQueryTest < ActiveSupport::TestCase
  def parse(text, **) = Forum::Thread::ParseSearchQuery.(text, **)

  test "leaves plain words as the terms" do
    assert_equal "borrow checker", parse("  borrow   checker ").terms
    assert_empty parse("")
    assert_empty parse(nil)
    refute_empty parse("borrow")
    refute parse("borrow").filters?
  end

  test "keeps quoted phrases, or and minus signs in the terms" do
    assert_equal '"borrow checker" or -mutex', parse('"borrow checker" or -mutex').terms
  end

  test "reads @handle and user:" do
    create :user, handle: "alice"
    assert_equal %w[alice], parse("@alice").users
    assert_equal %w[alice bob], parse("user:alice,@bob").users
    assert_equal %w[alice], parse('user:"alice"').users
    assert_equal %w[me], parse("@me").users
    assert_equal "lifetimes", parse("@alice lifetimes").terms
  end

  test "reads started: and created:" do
    assert_equal %w[alice], parse("started:@alice").started_by
    assert_equal %w[alice], parse("created:alice").started_by
    assert_empty parse("started:@alice").users
  end

  test "reads #category, #parent:sub and category:" do
    assert_equal %w[programming], parse("#programming").categories
    assert_equal %w[support support/questions], parse("#Support,support:questions").categories
    assert_equal %w[building-exercism/moderators], parse("#building-exercism:moderators").categories
    assert_equal %w[building-exercism/website ruby], parse("category:building-exercism/website,Ruby").categories
  end

  test "reads track: and exercise:" do
    assert_equal %w[ruby general], parse("track:ruby,general").tracks
    assert_equal %w[csharp], parse("track:CSharp").tracks
    assert_equal %w[two-fer], parse("exercise:two-fer").exercises
  end

  test "reads locale:, in any case, and leaves an unknown one in the words" do
    assert_equal %w[pt-BR de], parse("locale:pt-br,DE").locales
    assert_equal "locale:xx", parse("locale:xx").terms
  end

  test "reads status:" do
    assert_equal %i[open resolved], parse("status:open status:RESOLVED").statuses
    assert_equal %i[locked unresolved noreplies], parse("status:locked status:unresolved status:noreplies").statuses
    assert_equal %i[resolved unresolved], parse("status:solved status:unsolved status:answered").statuses
    assert_equal "status:later", parse("status:later").terms
    assert_empty parse("status:later").statuses
  end

  test "reads in:" do
    query = parse("in:title in:first in:replies in:pinned in:likes in:posted in:started in:watching in:unseen")
    assert_equal %i[title first replies], query.scopes
    assert query.pinned
    assert_equal %i[likes posted started watching unseen], query.personal
    assert_equal "in:nowhere", parse("in:nowhere").terms
  end

  test "reads with:images" do
    assert parse("with:images").images
    assert_equal "with:videos", parse("with:videos").terms
    refute parse("with:videos").images
  end

  test "reads the post and view counts" do
    query = parse("min_posts:3 max_posts:10 min_views:100 max_views:5000")
    assert_equal [3, 10, 100, 5000], [query.min_posts, query.max_posts, query.min_views, query.max_views]
    assert_equal "min_posts:many", parse("min_posts:many").terms
  end

  test "reads order:" do
    assert_equal :likes, parse("order:likes").order
    assert_equal :oldest, parse("order:Oldest").order
    assert_equal :relevance, parse("order:relevance").order
    assert_nil parse("order:random").order
    assert_equal "order:random", parse("order:random").terms
  end

  test "reads dates as a year, a month, a day or a number of days, with `before` stopping at the start of the period" do
    assert_equal Date.new(2026, 1, 1), parse("after:2026").after
    assert_equal Date.new(2026, 1, 1), parse("before:2026").before
    assert_equal Date.new(2026, 3, 1), parse("after:2026-03").after
    assert_equal Date.new(2026, 3, 1), parse("before:2026-03").before
    assert_equal Date.new(2026, 3, 9), parse("after:2026-03-09").after
    assert_equal Date.new(2026, 3, 9), parse("before:2026-03-09").before
    travel_to Time.utc(2026, 12, 6, 12) do
      assert_equal Date.new(2026, 11, 29), parse("after:7").after
      assert_equal Date.new(2026, 11, 29), parse("before:7").before
    end
    assert_equal "after:yesterday before:2026-13-45", parse("after:yesterday before:2026-13-45").terms
    assert_nil parse("before:2026-13-45").before
  end

  test "keeps the later after and the earlier before when both come from the text and the options" do
    query = parse("after:2026-03-01 before:2026-06-01", after: Date.new(2026, 4, 1), before: Date.new(2026, 7, 1))
    assert_equal Date.new(2026, 4, 1), query.after
    assert_equal Date.new(2026, 6, 1), query.before
  end

  test "searches for @word and #word that name no user or category" do
    query = parse("@Override #include #programming:nothing @me")

    assert_equal "@Override #include #programming:nothing", query.terms
    assert_equal %w[me], query.users
    assert_empty query.categories
  end

  test "always reads the long forms as filters, even for names that don't exist" do
    query = parse("user:nobody category:nothing")

    assert_equal %w[nobody], query.users
    assert_equal %w[nothing], query.categories
    assert_empty query.terms
  end

  test "leaves unknown filters in the terms" do
    create :user, handle: "alice"
    query = parse("colour:red @alice site:example.com")
    assert_equal "colour:red site:example.com", query.terms
    assert_equal %w[alice], query.users
  end

  test "quoted values and phrases" do
    assert_equal %w[alice], parse('user:"alice" "a phrase with track:ruby"').users
    assert_empty parse('"a phrase with track:ruby"').tracks
    assert_equal '"a phrase with track:ruby"', parse('"a phrase with track:ruby"').terms
    assert_equal %w[two-fer], parse('exercise:"two-fer"').exercises
  end

  test "does not read an empty value or a lone symbol" do
    assert_equal "track: @ #", parse("track: @ #").terms
  end

  test "is case-insensitive about filter names and values" do
    assert_equal %w[ruby], parse("TRACK:Ruby").tracks
    assert_equal %i[locked], parse("Status:Locked").statuses
  end

  test "reads only the start of a very long query" do
    assert_operator parse("a " * 1000).terms.length, :<=, Forum::Thread::ParseSearchQuery::MAX_LENGTH
  end
end
