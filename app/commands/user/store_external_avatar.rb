# Stores an avatar just downloaded from another host, so that we never fetch it
# from outside again. A picture is attached as if the user had uploaded it.
# Either way, the external URL is cleared and the version bumped, so browsers
# and the CDN stop using the old image. The user didn't change anything, so
# their updated_at stays as it was.
#
# Pass nil as the image if it has gone. Those users, and users still on
# GitHub's generated identicon, get the placeholder.
#
# Gravatar URLs are left in place for now. A missing Gravatar returns a
# generated image with a 200, so they need their own rule.
class User::StoreExternalAvatar
  include Mandate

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

    User::UpdateAvatar.(user, { io: StringIO.new(image), filename: "avatar.#{content_type.split('/').last}", content_type: },
      touch_user: false)
  end

  def forget_external_avatar!
    return if user.attributes['avatar_url'].blank?

    user.update_column(:avatar_url, nil)
    User::IncrementVersion.(user)
  end

  def gravatar?
    URI.parse(url.to_s).host.to_s.downcase.end_with?("gravatar.com")
  rescue URI::InvalidURIError
    false
  end

  def keep_image? = !image.to_s.empty? && User::AVATAR_CONTENT_TYPES.include?(content_type) && !User::DetermineIfIdenticon.(image)

  memoize
  def content_type = Marcel::MimeType.for(StringIO.new(image.to_s))
end
