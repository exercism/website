require "test_helper"

class Exercise::RetrieveByTitleTest < ActiveSupport::TestCase
  test "matches the English title and the slug" do
    track = create :track
    bob = create :practice_exercise, track:, title: "Bob", slug: "bobby"
    food = create :practice_exercise, track:, title: "Food Chain", slug: "food-chain"

    assert_equal [bob], Exercise::RetrieveByTitle.("BOB", [track]).to_a
    assert_equal [bob], Exercise::RetrieveByTitle.("bobby", [track]).to_a
    assert_equal [food], Exercise::RetrieveByTitle.("chain", [track]).to_a
    assert_empty Exercise::RetrieveByTitle.("leap", [track])
  end

  test "only matches exercises in the given tracks" do
    ruby = create :track, slug: "ruby"
    python = create :track, slug: "python"
    ruby_bob = create :practice_exercise, track: ruby, slug: "bob"
    create :practice_exercise, track: python, slug: "bob"

    assert_equal [ruby_bob], Exercise::RetrieveByTitle.("bob", [ruby]).to_a
  end

  test "matches translated titles in another locale" do
    ruby = create :track, slug: "ruby"
    python = create :track, slug: "python"
    ruby_prime_factors = create :practice_exercise, track: ruby, title: "Prime Factors", slug: "prime-factors"
    python_prime_factors = create :practice_exercise, track: python, title: "Prime Factors", slug: "prime-factors"
    ruby_leap = create :practice_exercise, track: ruby, title: "Leap", slug: "leap"

    with_published_translations({}) do
      publish_translated_metadata!(:hu, ruby.translation_metadata_repo_name, {
        "exercise:prime-factors:name" => "Prímtényezők",
        "exercise:leap:name" => "Szökőév"
      })

      I18n.with_locale(:hu) do
        assert_equal [ruby_prime_factors, python_prime_factors],
          Exercise::RetrieveByTitle.("TÉNYEZŐ", [ruby, python]).order(:id).to_a
        assert_equal [ruby_prime_factors], Exercise::RetrieveByTitle.("tényező", [ruby]).to_a
        assert_equal [ruby_prime_factors], Exercise::RetrieveByTitle.("factors", [ruby]).to_a
        assert_equal [ruby_leap], Exercise::RetrieveByTitle.("szökő", [ruby, python]).to_a
      end

      assert_empty Exercise::RetrieveByTitle.("tényező", [ruby, python])
    end
  end
end
