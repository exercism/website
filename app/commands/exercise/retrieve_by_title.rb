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

  # Translated names are not in the database. Each track's metadata catalog
  # holds them as "exercise:<slug>:name", so the matching slugs come from it.
  def translated_slugs
    return [] if I18n.locale == I18n.default_locale

    tracks.filter_map do |track|
      slugs = translated_names(track).filter_map { |slug, name| slug if name.downcase.include?(downcased_word) }
      [track, slugs] if slugs.any?
    end
  end

  def translated_names(track)
    TranslationRepo.metadata(I18n.locale, track.translation_metadata_repo_name).filter_map do |unit_id, text|
      match = unit_id.match(/\Aexercise:(.+):name\z/)
      [match[1], text] if match && text.is_a?(String)
    end
  end

  memoize
  def downcased_word = word.downcase
end
