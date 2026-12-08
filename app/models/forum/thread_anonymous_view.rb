class Forum::ThreadAnonymousView < ApplicationRecord
  # A view is kept for a day, so a visitor who comes back after that counts again
  # (see DeleteExpiredForumAnonymousViewsJob).
  KEEP_FOR = 24.hours

  belongs_to :thread, class_name: "Forum::Thread"

  scope :expired, -> { where(created_at: ...KEEP_FOR.ago) }
end
