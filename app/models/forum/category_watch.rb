# A user watching one of the forum's thread lists: a category, or only its
# threads about a track, an exercise, no track (general) or a language.
# Watching a top-level category covers its subcategories too. A thread muted by
# the user (a Forum::ThreadWatch with watching false) stays muted, whatever
# categories they watch.
class Forum::CategoryWatch < ApplicationRecord
  # The filter of a watch on a whole category.
  NO_FILTER = { track_id: nil, exercise_id: nil, locale: nil, general: false }.freeze

  belongs_to :user
  belongs_to :track, optional: true
  belongs_to :exercise, optional: true
  attribute :category, Forum::Category::Type.new

  validates :category, presence: true

  # The watches on exactly this list.
  scope :on_list, ->(category, filter) { where(category:, **NO_FILTER, **filter) }

  # The watches on this list, and on the wider lists that include it. Given a
  # thread's category and keys, the watches on every list that shows the thread.
  scope :covering, lambda { |category, track_id: nil, exercise_id: nil, locale: nil, general: false|
    where(
      category: [category.parent, category].compact,
      track_id: [nil, track_id], exercise_id: [nil, exercise_id], locale: [nil, locale], general: [false, general]
    )
  }

  # The track is a Track, Forum::Thread::Filter::GENERAL or nil.
  def self.filter_for(track: nil, exercise: nil, locale: nil)
    return { general: true } if track == Forum::Thread::Filter::GENERAL

    { track_id: track&.id, exercise_id: exercise&.id, locale: }.compact
  end

  # Only what narrows the list, such as { track_id: 5 }, so it is empty for a
  # whole category.
  def filter = attributes.symbolize_keys.slice(*NO_FILTER.keys).compact_blank

  # A narrower list sorts after the wider lists that include it.
  def specificity = [filter.size, category.parent ? 1 : 0]

  # Such as "Programming › Ruby › Bob", as in the list's heading
  def list_name
    [
      category.parent&.name,
      category.name,
      (I18n.t("forum.general_track") if general?),
      track&.title,
      exercise&.title,
      (Forum.locale_name(locale) if locale)
    ].compact.join(" › ")
  end
end
