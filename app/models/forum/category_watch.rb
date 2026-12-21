class Forum::CategoryWatch < ApplicationRecord
  NO_FILTER = { track_id: nil, exercise_id: nil, locale: nil, general: false }.freeze

  belongs_to :user
  belongs_to :track, optional: true
  belongs_to :exercise, optional: true
  attribute :category, Forum::Category::Type.new

  validates :category, presence: true

  scope :on_list, ->(category, filter) { where(category:, **NO_FILTER, **filter) }

  scope :covering, lambda { |category, track_id: nil, exercise_id: nil, locale: nil, general: false|
    where(
      category: [category.parent, category].compact,
      track_id: [nil, track_id], exercise_id: [nil, exercise_id], locale: [nil, locale], general: [false, general]
    )
  }

  def self.filter_for(track: nil, exercise: nil, locale: nil)
    return { general: true } if track == Forum::Thread::Filter::GENERAL

    { track_id: track&.id, exercise_id: exercise&.id, locale: }.compact
  end

  def filter = attributes.symbolize_keys.slice(*NO_FILTER.keys).compact_blank

  def specificity = [filter.size, category.parent ? 1 : 0]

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
