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

  # The image address in a post's HTML or markdown, as an http(s) URL, if the
  # image is on another site. Our own images, and relative ones, give nil.
  def self.remote_url_for(src)
    uri = URI.parse(src.to_s.strip)
    return unless uri.scheme.nil? ? uri.host.present? : uri.is_a?(URI::HTTP)
    return if uri.host.blank? || uri.host.casecmp?(own_host)

    uri.scheme.nil? ? "https:#{uri}" : uri.to_s
  rescue URI::InvalidURIError
    nil
  end

  # An image with no host, or on our own host, can load from a post.
  def self.own_url?(src)
    uri = URI.parse(src.to_s.strip)
    uri.scheme.nil? && uri.host.nil? || uri.host.to_s.casecmp?(own_host)
  rescue URI::InvalidURIError
    false
  end

  def self.own_host = URI.parse(Exercism::Routes.root_url).host

  private
  def file_must_be_an_allowed_image
    return errors.add(:file, "must be attached") unless file.attached?

    errors.add(:file, "must be a PNG, JPEG, GIF, WebP or SVG image") unless CONTENT_TYPES.include?(file.content_type)
    errors.add(:file, "must be smaller than 5MB") if file.byte_size > MAX_SIZE
  end
end
