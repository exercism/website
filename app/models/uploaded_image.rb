# An image that someone added to their writing, such as a forum post or a
# private message, through a composer (see API::UploadedImagesController). The
# file lives in Active Storage, like users' avatars, and the Markdown embeds it
# by URL. SVGs are stored as PNGs (see UploadedImage::Create).
#
# Each model that shows these images includes UsesUploadedImages, which records
# the images each record shows (UploadedImage::Reference). A nightly job
# deletes an image, and its file, once nothing has shown it for a day (see
# UploadedImage::DeleteAbandoned).
class UploadedImage < ApplicationRecord
  CONTENT_TYPES = %w[image/png image/jpeg image/gif image/webp].freeze
  MAX_SIZE = 5.megabytes
  # How long an image is kept after nothing shows it any more. It covers an
  # author who uploads an image and posts it later, or cuts it out of a draft
  # and pastes it back.
  ABANDONED_AFTER = 24.hours

  belongs_to :user
  has_many :references, class_name: "UploadedImage::Reference", inverse_of: :uploaded_image, dependent: :delete_all
  has_one_attached :file

  scope :abandoned, -> { where(unreferenced_at: ...ABANDONED_AFTER.ago).where.missing(:references) }

  before_validation :shorten_filename
  validate :file_must_be_an_allowed_image

  def url = Exercism::Routes.rails_storage_proxy_url(file)

  # The images whose addresses appear anywhere in the text, such as a post's
  # markdown. An address only counts if Active Storage signed it.
  def self.in_text(text)
    blob_ids = text.to_s.scan(PROXY_URL_PATH).flatten.uniq.filter_map { |signed_id| ActiveStorage::Blob.find_signed(signed_id)&.id }
    joins(:file_attachment).where(active_storage_attachments: { blob_id: blob_ids })
  end

  # The image address in some HTML or markdown, as an http(s) URL, if the
  # image is on another site. Our own images, and relative ones, give nil.
  def self.remote_url_for(src)
    uri = URI.parse(src.to_s.strip)
    return unless uri.scheme.nil? ? uri.host.present? : uri.is_a?(URI::HTTP)
    return if uri.host.blank? || uri.host.casecmp?(own_host)

    uri.scheme.nil? ? "https:#{uri}" : uri.to_s
  rescue URI::InvalidURIError
    nil
  end

  # An image with no host, or on our own host, can load from a post or message.
  def self.own_url?(src)
    uri = URI.parse(src.to_s.strip)
    uri.scheme.nil? && uri.host.nil? || uri.host.to_s.casecmp?(own_host)
  rescue URI::InvalidURIError
    false
  end

  def self.own_host = URI.parse(Exercism::Routes.root_url).host

  # The signed blob id in an address made by #url.
  PROXY_URL_PATH = %r{/rails/active_storage/blobs/proxy/([^/\s"'<>()]+)/}
  private_constant :PROXY_URL_PATH

  private
  # active_storage_blobs.filename holds 255 characters, and some diagram tools
  # name an image after its encoded source, such as "pako:eNqNVltvmzAU...png"
  # at 900 characters.
  def shorten_filename
    blob = file.blob if file.attached?
    return unless blob&.new_record? && blob.filename.to_s.length > MAX_FILENAME_LENGTH

    blob.filename = shortened(blob.filename)
  end

  def shortened(filename)
    extension = filename.extension_with_delimiter
    extension = "" if extension.length > MAX_EXTENSION_LENGTH
    filename.base.first(MAX_FILENAME_LENGTH - extension.length) + extension
  end

  MAX_FILENAME_LENGTH = 255
  MAX_EXTENSION_LENGTH = 10
  private_constant :MAX_FILENAME_LENGTH, :MAX_EXTENSION_LENGTH

  def file_must_be_an_allowed_image
    return errors.add(:file, :not_attached) unless file.attached?

    errors.add(:file, :not_an_image) unless CONTENT_TYPES.include?(file.content_type)
    errors.add(:file, :too_big) if file.byte_size > MAX_SIZE
  end
end
