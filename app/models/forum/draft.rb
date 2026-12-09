class Forum::Draft < ApplicationRecord
  belongs_to :user
  # Destroying a reference starts its upload's day of grace (see
  # Forum::UploadReference), so a draft destroys its references itself.
  has_many :upload_references, class_name: "Forum::UploadReference", inverse_of: :draft, dependent: :destroy
  attribute :category, Forum::Category::Type.new

  KEY_FORMAT = /\A(new-thread|reply-\d+)\z/

  validates :key, format: { with: KEY_FORMAT }
  validates :title, length: { maximum: 255 }
  validates :content_markdown, length: { maximum: 100_000 }

  after_save :update_upload_references, if: :saved_change_to_content_markdown?

  def self.reply_key(thread) = "reply-#{thread.id}"
  NEW_THREAD_KEY = "new-thread".freeze

  def update_upload_references = Forum::Upload::UpdateReferences.(self, content_markdown)
end
