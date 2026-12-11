class Forum::ThreadReading < ApplicationRecord
  belongs_to :user
  belongs_to :thread, class_name: "Forum::Thread"
end
