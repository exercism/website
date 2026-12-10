class Forum::Draft < ApplicationRecord
  include UsesUploadedImages

  belongs_to :user
  attribute :category, Forum::Category::Type.new

  KEY_FORMAT = /\A(new-thread|reply-\d+)\z/
  MAX_CONTENT_LENGTH = 100_000
  MAX_PER_USER = 50

  validates :key, format: { with: KEY_FORMAT }
  validates :title, length: { maximum: 255 }
  validates :content_markdown, length: { maximum: MAX_CONTENT_LENGTH }

  uploaded_images_in :content_markdown

  def self.reply_key(thread) = "reply-#{thread.id}"
  NEW_THREAD_KEY = "new-thread".freeze
end
