require 'open-uri'

# Returns the bytes and content type of a user's avatar, for AvatarsController
# and AvatarDataUri. Only the image formats in User::AVATAR_CONTENT_TYPES are
# returned. Anything else falls back to the placeholder.
#
# Pass a variant (such as :thumb) to get that variant of an uploaded avatar.
# Variants are converted to PNG, so they work for uploads in any format.
#
# This is the only place that fetches an external avatar. Once fetched, it is
# stored, so the next request is served from our own storage. If the download
# fails for a reason that may be temporary, this raises
# User::DownloadExternalAvatar::FailedError and nothing is stored.
class User::RetrieveAvatar
  include Mandate

  initialize_with :user, variant: nil

  def self.placeholder_url = "#{Exercism.config.website_icons_host}/placeholders/user-avatar.svg"

  def call
    return attached_variant if variant && user.avatar.attached?
    return attached_avatar if attached_avatar_allowed?
    return external_avatar if external_avatar_url.present?

    placeholder
  end

  private
  def attached_avatar_allowed?
    user.avatar.attached? && allowed_content_type?(user.avatar.content_type)
  end

  def attached_avatar = [user.avatar.download, user.avatar.content_type]

  def attached_variant
    data = user.avatar.variant(variant).processed.download
    [data, Marcel::MimeType.for(StringIO.new(data))]
  end

  def external_avatar
    store_external_avatar!(external_image)
    return placeholder unless allowed_content_type?(external_content_type)
    return placeholder if User::DetermineIfIdenticon.(external_image)

    [external_image, external_content_type]
  end

  # The caller already has the bytes it needs, so a failed save mustn't fail
  # the request.
  def store_external_avatar!(image)
    User::StoreExternalAvatar.(user, external_avatar_url, image)
  rescue StandardError => e
    Sentry.capture_exception(e)
  end

  # The placeholder is our own SVG, so we allow it by URL.
  def placeholder
    file = URI.parse(self.class.placeholder_url).open
    [file.read, file.content_type]
  end

  def allowed_content_type?(content_type) = User::AVATAR_CONTENT_TYPES.include?(content_type)

  # User#avatar_url is overridden to point at our own avatars host, so the
  # external URL has to come off the attributes directly.
  memoize
  def external_avatar_url = user.attributes['avatar_url']

  memoize
  def external_image = User::DownloadExternalAvatar.(external_avatar_url)

  memoize
  def external_content_type = external_image && Marcel::MimeType.for(StringIO.new(external_image))
end
