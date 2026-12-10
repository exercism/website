class Exercise::RetrieveByTitle
  include Mandate

  initialize_with :word, :tracks

  def call
    translated_slugs.reduce(english_matches) do |matches, (track, slugs)|
      matches.or(Exercise.where(track:, slug: slugs))
    end
  end

  private
  def english_matches
    Exercise.where(track: tracks).
      where("exercises.slug ILIKE :pattern OR exercises.title ILIKE :pattern", pattern: "%#{word}%")
  end

  # Translated names are not in the database, so the matching slugs come from
  # each track's metadata catalog.
  def translated_slugs
    return [] if I18n.locale == I18n.default_locale

    tracks.filter_map do |track|
      names = TranslationRepo.exercise_names(I18n.locale, track.translation_metadata_repo_name)
      slugs = names.filter_map { |slug, name| slug if name.include?(downcased_word) }
      [track, slugs] if slugs.any?
    end
  end

  memoize
  def downcased_word = word.downcase
end
