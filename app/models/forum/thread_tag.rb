class Forum::ThreadTag < ApplicationRecord
  belongs_to :thread, class_name: "Forum::Thread"
  belongs_to :tag, class_name: "Forum::Tag", counter_cache: :threads_count
end
