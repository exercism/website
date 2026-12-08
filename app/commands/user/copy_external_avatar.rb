require 'open-uri'

# Copies an avatar from GitHub (or another host) into the user's own avatar
# attachment, so that we never fetch it from outside again.
#
# GitHub's generated identicons aren't worth keeping, so those users get the
# placeholder. An identicon is a 420x420 PNG of one colour on a #f0f0f0
# background, and GitHub serves one even for deleted accounts.
#
# Gravatar URLs are left in place for now. A missing Gravatar returns a
# generated image with a 200, so they need their own rule.
class User::CopyExternalAvatar
  include Mandate

  queue_as :default

  initialize_with :user, :url

  OPEN_TIMEOUT = 5
  READ_TIMEOUT = 10
  GONE_STATUSES = %w[404 410].freeze
  IDENTICON_SIZE = 420
  IDENTICON_BACKGROUND = [240, 240, 240].freeze

  def call
    return if user.avatar.attached?
    return if url.blank?
    return if gravatar?

    store_avatar!
    forget_external_avatar!
  end

  private
  def store_avatar!
    return unless keep_image?
    return if user.reload.avatar.attached?

    User::UpdateAvatar.(user, { io: StringIO.new(image), filename: "avatar.#{content_type.split('/').last}", content_type: })
  end

  # The user is now served from the attachment or the placeholder, so the old
  # URL goes, and the new version stops browsers and the CDN using the old image.
  def forget_external_avatar!
    return if user.attributes['avatar_url'].blank?

    user.update_column(:avatar_url, nil)
    User::IncrementVersion.(user)
  end

  # A 404 or 410 means the image has gone (a dead link). Anything else, such as
  # a 429 or a 5xx, may be temporary, so it raises and the job is retried.
  def download
    return nil unless uri.is_a?(URI::HTTP)

    uri.open(open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT, &:read)
  rescue OpenURI::HTTPError => e
    raise unless GONE_STATUSES.include?(e.io.status.first)

    nil
  end

  def identicon?
    return false unless content_type == "image/png"

    vips = Vips::Image.new_from_buffer(image, "")
    return false unless vips.width == IDENTICON_SIZE && vips.height == IDENTICON_SIZE

    vips = vips.flatten(background: [255]) if vips.has_alpha?
    vips = vips.colourspace(:srgb)
    colours = vips.write_to_memory.unpack("C*").each_slice(vips.bands).to_a.uniq
    colours.size == 2 && colours.include?(IDENTICON_BACKGROUND)
  end

  def keep_image? = !image.to_s.empty? && User::AVATAR_CONTENT_TYPES.include?(content_type) && !identicon?
  def gravatar? = host.end_with?("gravatar.com")
  def host = uri&.host.to_s.downcase

  memoize
  def uri
    URI.parse(url)
  rescue URI::InvalidURIError
    nil
  end

  memoize
  def image = download

  memoize
  def content_type = Marcel::MimeType.for(StringIO.new(image))
end
