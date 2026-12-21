class Forum::PostRevision < ApplicationRecord
  belongs_to :post, class_name: "Forum::Post"
  belongs_to :user
end
