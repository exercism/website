# A user watching a category. Watching a top-level category covers its
# subcategories too. A thread muted by the user (a Forum::ThreadWatch with
# watching false) stays muted, whatever categories they watch.
class Forum::CategoryWatch < ApplicationRecord
  belongs_to :user
  belongs_to :category, class_name: "Forum::Category"
end
