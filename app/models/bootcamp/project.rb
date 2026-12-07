# The bootcamp has moved to Jiki. This model stays so that users can download
# the code they wrote in it.
class Bootcamp::Project < ApplicationRecord
  has_many :exercises, dependent: :destroy, class_name: "Bootcamp::Exercise"
end
