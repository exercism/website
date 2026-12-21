# No foreign key: a check outlives its thread, as the reputation earned there does.
class Forum::ThreadReputationCheck < ApplicationRecord
  belongs_to :thread, class_name: "Forum::Thread"
end
