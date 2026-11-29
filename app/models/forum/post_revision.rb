# One row holds a version of a post that a later edit replaced.
class Forum::PostRevision < ApplicationRecord
  belongs_to :post, class_name: "Forum::Post"
  belongs_to :user
end
