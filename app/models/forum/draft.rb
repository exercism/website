class Forum::Draft < ApplicationRecord
  belongs_to :user
  belongs_to :category, class_name: "Forum::Category", optional: true

  KEY_FORMAT = /\A(new-thread|reply-\d+)\z/

  validates :key, format: { with: KEY_FORMAT }
  validates :title, length: { maximum: 255 }
  validates :content_markdown, length: { maximum: 100_000 }

  def self.reply_key(thread) = "reply-#{thread.id}"
  NEW_THREAD_KEY = "new-thread".freeze
end
