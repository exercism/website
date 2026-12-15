require "test_helper"

class Track::RetrieveUnimplementedPracticeExercisesTest < ActiveSupport::TestCase
  test "does not include foregone exercises" do
    track = create :track
    create(:generic_exercise, slug: 'alphametics')
    create(:generic_exercise, slug: 'anagram')
    create(:generic_exercise, slug: 'leap')
    create(:generic_exercise, slug: 'zipper')

    unimplemented_exercise_slugs = Track::RetrieveUnimplementedPracticeExercises.(track).map(&:slug)

    assert_equal_arrays %w[anagram leap], unimplemented_exercise_slugs
  end

  test "does not include implemented exercises" do
    track = create :track
    create :practice_exercise, slug: 'leap'
    create :practice_exercise, slug: 'hamming'

    create :generic_exercise, slug: 'forth'
    create :generic_exercise, slug: 'bob'
    create :generic_exercise, slug: 'leap'
    create :generic_exercise, slug: 'hamming'

    unimplemented_exercise_slugs = Track::RetrieveUnimplementedPracticeExercises.(track).map(&:slug)

    assert_equal_arrays %w[bob forth], unimplemented_exercise_slugs
  end

  test "includes unimplemented" do
    track = create :track
    create :practice_exercise, slug: 'leap'
    create :practice_exercise, slug: 'hamming'

    create :generic_exercise, slug: 'forth'
    create :generic_exercise, slug: 'bob'
    create :generic_exercise, slug: 'leap'
    create :generic_exercise, slug: 'hamming'

    unimplemented_exercise_slugs = Track::RetrieveUnimplementedPracticeExercises.(track).map(&:slug)

    assert_equal_arrays %w[bob forth], unimplemented_exercise_slugs
  end

  test "includes foregone exercises when git commit is missing" do
    track = create :track
    create(:generic_exercise, slug: 'alphametics')
    create(:generic_exercise, slug: 'anagram')

    Git::Track.any_instance.stubs(:foregone_exercises).raises(Git::MissingCommitError)

    unimplemented_exercise_slugs = Track::RetrieveUnimplementedPracticeExercises.(track).map(&:slug)

    assert_equal_arrays %w[alphametics anagram], unimplemented_exercise_slugs
  end
end
