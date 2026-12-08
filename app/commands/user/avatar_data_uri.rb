# Inlines a user's avatar as a PNG data URI, for the image generator.
#
# The generator runs in a Lambda that would have to fetch any URL it is given
# through a NAT, so we hand it the bytes instead. User::RetrieveAvatar gets
# them: the small :thumb variant of an uploaded avatar, or, the first time,
# the image from the external host.
#
# Returns nil rather than raising if there's nothing to inline (or if anything
# goes wrong), so callers can fall back to avatar_url. A slow or dead
# third-party avatar host must never fail a render.
class User::AvatarDataUri
  include Mandate

  initialize_with :user

  def call
    return nil unless user.has_avatar?
    return nil unless User::AVATAR_CONTENT_TYPES.include?(content_type)

    data_uri(thumbnailed(data))
  rescue User::DownloadExternalAvatar::FailedError
    nil
  rescue StandardError => e
    Sentry.capture_exception(e)
    nil
  end

  private
  # The same treatment the :thumb variant gets (see User's has_one_attached
  # block). convert: :png is load-bearing - satori sniffs magic bytes and
  # ignores the data URI's MIME label, and it cannot decode BMP or SVG.
  def thumbnailed(data)
    source = Tempfile.new(%w[avatar-source], binmode: true)
    source.write(data)
    source.flush

    thumbnail = ImageProcessing::Vips.
      source(source.path).
      convert("png").
      resize_to_fill(200, 200).()

    File.binread(thumbnail.path)
  ensure
    source&.close!
    thumbnail&.close!
  end

  def data_uri(data) = "data:image/png;base64,#{Base64.strict_encode64(data)}"
  def data = avatar.first
  def content_type = avatar.last

  memoize
  def avatar = User::RetrieveAvatar.(user, variant: :thumb)
end
