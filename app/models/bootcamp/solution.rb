# The bootcamp has moved to Jiki. This model stays so that users can download
# the code they wrote in it.
class Bootcamp::Solution < ApplicationRecord
  belongs_to :user
  belongs_to :exercise, class_name: "Bootcamp::Exercise"
  has_many :submissions, dependent: :destroy, class_name: "Bootcamp::Submission"

  before_create do
    self.uuid = SecureRandom.uuid
  end
end
