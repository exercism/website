class Forum::Like < ApplicationRecord
  belongs_to :user
  belongs_to :post, class_name: "Forum::Post"
end
