# An image added to a post through the composer. The file lives in Active
# Storage, like users' avatars, and posts embed it by URL. SVGs are stored as
# PNGs (see Forum::Upload::Create).
class Forum::Upload < ApplicationRecord
  CONTENT_TYPES = %w[image/png image/jpeg image/gif image/webp].freeze
  MAX_SIZE = 5.megabytes

  belongs_to :user
  has_one_attached :file

  validate :file_must_be_an_allowed_image

  def url = Exercism::Routes.rails_storage_proxy_url(file)

  private
  def file_must_be_an_allowed_image
    return errors.add(:file, "must be attached") unless file.attached?

    errors.add(:file, "must be a PNG, JPEG, GIF, WebP or SVG image") unless CONTENT_TYPES.include?(file.content_type)
    errors.add(:file, "must be smaller than 5MB") if file.byte_size > MAX_SIZE
  end
end
