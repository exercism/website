require 'open-uri'

# Copies an avatar from GitHub (or another host) into the user's own avatar
# attachment, so that we never fetch it from outside again.
#
# Generated avatars aren't worth keeping, so those users get the placeholder:
# GitHub's identicons (a 420x420 PNG of one colour on a #f0f0f0 background,
# even for deleted accounts) and Discord's default avatars.
#
# Gravatar URLs are left in place for now. A missing Gravatar returns a
# generated image with a 200, so they need their own rule.
class User::CopyExternalAvatar
  include Mandate

  queue_as :default

  initialize_with :user, :url

  OPEN_TIMEOUT = 5
  READ_TIMEOUT = 10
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

  # A 4xx means the image has gone (a deleted account or a dead link). Anything
  # else may be temporary, so it raises and the job is retried.
  def download
    return nil unless uri.is_a?(URI::HTTP)

    uri.open(open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT, &:read)
  rescue OpenURI::HTTPError => e
    raise unless e.io.status.first.start_with?("4")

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
  def discord_default? = host == "cdn.discordapp.com" && uri.path.start_with?("/embed/avatars/")
  def host = uri&.host.to_s.downcase

  memoize
  def uri
    URI.parse(url)
  rescue URI::InvalidURIError
    nil
  end

  memoize
  def image = discord_default? ? nil : download

  memoize
  def content_type = Marcel::MimeType.for(StringIO.new(image))
end
