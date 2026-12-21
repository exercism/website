class Forum::ThreadAnonymousView < ApplicationRecord
  KEEP_FOR = 24.hours

  belongs_to :thread, class_name: "Forum::Thread"

  scope :expired, -> { where(created_at: ...KEEP_FOR.ago) }
end
