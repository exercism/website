# Stores an avatar just downloaded from another host, so that we never fetch it
# from outside again. A picture is attached as if the user had uploaded it.
# Either way, the external URL is cleared and the version bumped, so browsers
# and the CDN stop using the old image.
#
# Pass nil as the image if it has gone. Those users, and users still on
# GitHub's generated identicon, get the placeholder. An identicon is a 420x420
# PNG of one colour on a #f0f0f0 background, and GitHub serves one even for
# deleted accounts.
#
# Gravatar URLs are left in place for now. A missing Gravatar returns a
# generated image with a 200, so they need their own rule.
class User::StoreExternalAvatar
  include Mandate

  IDENTICON_SIZE = 420
  IDENTICON_BACKGROUND = [240, 240, 240].freeze

  initialize_with :user, :url, :image

  def call
    return if gravatar?

    attach_avatar!
    forget_external_avatar!
  end

  private
  # Another request may have stored the avatar while this one was downloading
  # it, or the user may have uploaded their own, so we check again first.
  def attach_avatar!
    return unless keep_image?
    return if user.reload.avatar.attached?

    User::UpdateAvatar.(user, { io: StringIO.new(image), filename: "avatar.#{content_type.split('/').last}", content_type: })
  end

  def forget_external_avatar!
    return if user.attributes['avatar_url'].blank?

    user.update_column(:avatar_url, nil)
    User::IncrementVersion.(user)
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

  def gravatar?
    URI.parse(url.to_s).host.to_s.downcase.end_with?("gravatar.com")
  rescue URI::InvalidURIError
    false
  end

  def keep_image? = !image.to_s.empty? && User::AVATAR_CONTENT_TYPES.include?(content_type) && !identicon?

  memoize
  def content_type = Marcel::MimeType.for(StringIO.new(image.to_s))
end
