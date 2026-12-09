class Forum::Draft < ApplicationRecord
  include UsesUploadedImages

  belongs_to :user
  attribute :category, Forum::Category::Type.new

  KEY_FORMAT = /\A(new-thread|reply-\d+)\z/

  validates :key, format: { with: KEY_FORMAT }
  validates :title, length: { maximum: 255 }
  validates :content_markdown, length: { maximum: 100_000 }

  uploaded_images_in :content_markdown

  def self.reply_key(thread) = "reply-#{thread.id}"
  NEW_THREAD_KEY = "new-thread".freeze
end
