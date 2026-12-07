# The bootcamp has moved to Jiki. This model stays so that users can download
# the code they wrote in it.
class Bootcamp::Exercise < ApplicationRecord
  LANGUAGES = YAML.load_file(Rails.root / "config/bootcamp_exercise_languages.yml").freeze

  belongs_to :project, class_name: "Bootcamp::Project"
  has_many :solutions, dependent: :destroy, class_name: "Bootcamp::Solution"

  # nil if the exercise is missing from the list.
  def language = LANGUAGES.dig(project.slug, slug)
end
