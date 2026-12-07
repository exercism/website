# The bootcamp has moved to Jiki. This model stays so that users can download
# the code they wrote in it.
class Bootcamp::Submission < ApplicationRecord
  serialize :test_results, coder: JSONWithIndifferentAccess
  serialize :readonly_ranges, coder: JSONWithIndifferentAccess
  serialize :custom_functions, coder: JSONWithIndifferentAccess
  enum :status, { pass: 0, fail: 1, pass_bonus: 2, unknown: 3 }

  belongs_to :solution, class_name: "Bootcamp::Solution"

  before_create do
    self.uuid = SecureRandom.uuid
    self.status = test_results[:status]
    self.custom_functions = [] unless custom_functions.present?
  end
end
