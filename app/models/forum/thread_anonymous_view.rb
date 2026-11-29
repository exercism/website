class Forum::ThreadAnonymousView < ApplicationRecord
  belongs_to :thread, class_name: "Forum::Thread"
end
