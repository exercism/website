# Keep checks without a foreign key to their thread, so a check stays after the thread is deleted, as its reputation does.
class Forum::ThreadReputationCheck < ApplicationRecord
  belongs_to :thread, class_name: "Forum::Thread"
end
