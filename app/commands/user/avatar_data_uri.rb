require 'net/http'

# Inlines a user's avatar as a PNG data URI, for the image generator.
#
# The generator runs in a Lambda whose only route to the internet is a NAT
# gateway. Handing it a URL - ours or a third party's - meant every render
# fetched the avatar out through that NAT. The NAT is billed as a standing
# hourly charge, so the target is *zero* egress from that subnet, not less of
# it: every render has to be able to draw its avatar from inlined bytes.
#
# There are two sources:
#
#   1. An ActiveStorage attachment - read straight from S3 and inlined.
#   2. An external avatar_url (typically avatars.githubusercontent.com) for
#      users who never uploaded one. We fetch it here, in Rails, because Rails
#      runs in public subnets and egresses via the internet gateway. This
#      mirrors what AvatarsController already does for the public avatar path.
#
# Every share image render needs the avatar, and a slow avatar host holds a
# Puma thread for as long as the download takes, so we cache the result for a
# day. The cache key includes the uploaded attachment and the external URL, so
# an avatar the user uploads shows up straight away. A change to the image
# behind the same external URL can take up to a day to show.
#
# Returns nil rather than raising if there's nothing to inline (or if anything
# goes wrong), so callers can fall back to avatar_url. A slow or dead
# third-party avatar host must never fail a render.
class User::AvatarDataUri
  include Mandate

  initialize_with :user

  CACHE_EXPIRY = 1.day
  DOWNLOAD_TIMEOUT = 2
  MAX_REDIRECTS = 3

  # A refused, failed or slow download is a fact about a third-party host, so
  # we fall back without reporting it.
  DownloadFailedError = Class.new(StandardError)

  def call = Rails.cache.fetch(cache_key, expires_in: CACHE_EXPIRY, skip_nil: true) { generate }

  private
  def generate
    return attachment_data_uri if user.avatar.attached?
    return nil if external_avatar_url.blank?

    external_data_uri
  rescue DownloadFailedError, Timeout::Error
    nil
  rescue StandardError => e
    Sentry.capture_exception(e)
    nil
  end

  # Always the variant, never the original. Avatars are drawn at ~32-100px and
  # the originals are whatever was uploaded - there is a 352KB BMP in there -
  # so this is both a bandwidth and a correctness fix: satori cannot decode BMP
  # and errors out *after* downloading the whole thing.
  def attachment_data_uri
    variant = user.avatar.variant(:thumb).processed

    data_uri(variant.download)
  end

  def external_data_uri = data_uri(thumbnailed(download_external_avatar))

  # The timeout covers the whole download, redirects included. Net::HTTP
  # retries a GET once after a read timeout, so we turn that off too.
  def download_external_avatar
    Timeout.timeout(DOWNLOAD_TIMEOUT) { download(external_avatar_url, MAX_REDIRECTS) }
  end

  def download(url, redirects_left)
    uri = URI.parse(url)
    raise ArgumentError, "Unsupported avatar_url scheme" unless uri.is_a?(URI::HTTP)

    response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.is_a?(URI::HTTPS), max_retries: 0) do |http|
      http.get(uri.request_uri)
    end

    if response.is_a?(Net::HTTPRedirection) && redirects_left.positive?
      return download(URI.join(uri, response['location']).to_s, redirects_left - 1)
    end

    raise DownloadFailedError, "Avatar host responded #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    response.body
  end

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

  def cache_key = "user-avatar-data-uri/#{user.id}/#{avatar_source}"
  def avatar_source = user.avatar.attached? ? user.avatar.blob.key : Digest::SHA256.hexdigest(external_avatar_url.to_s)

  # User#avatar_url is overridden to point at our own avatars host, so the
  # external URL has to come off the attributes directly - same as
  # AvatarsController does.
  def external_avatar_url = user.attributes['avatar_url']
end
