# An image in a message imported from Discourse (see
# Conversation::DiscourseImport). The file lives in Active Storage, like
# users' avatars, and the message embeds it by URL. Each conversation has its
# own copy, so deleting a conversation deletes its images.
class Conversation::Upload < ApplicationRecord
  CONTENT_TYPES = %w[image/png image/jpeg image/gif image/webp].freeze

  belongs_to :conversation
  has_one_attached :file

  validate :file_must_be_an_allowed_image

  def url = Exercism::Routes.rails_storage_proxy_url(file)

  private
  def file_must_be_an_allowed_image
    return errors.add(:file, "must be attached") unless file.attached?

    errors.add(:file, "must be a PNG, JPEG, GIF or WebP image") unless CONTENT_TYPES.include?(file.content_type)
  end
end
