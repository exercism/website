require 'net/http'

# Downloads an avatar from another host. This can run inside a web request, so
# the whole download, redirects included, has to finish within two seconds.
# Net::HTTP retries a GET once after a timeout, so we turn that off too.
#
# Returns nil if the image has gone (a 404 or 410). Any other failure may be
# temporary (a 403 or 429 from rate limiting, a 5xx or a timeout), so it raises
# FailedError and the caller can try again later.
class User::DownloadExternalAvatar
  include Mandate

  FailedError = Class.new(StandardError)

  TIMEOUT = 2
  MAX_REDIRECTS = 3
  GONE_STATUSES = %w[404 410].freeze

  initialize_with :url

  def call
    Timeout.timeout(TIMEOUT) { download(url, MAX_REDIRECTS) }
  rescue Timeout::Error, SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError, Net::ProtocolError => e
    raise FailedError, "#{e.class}: #{e.message}"
  end

  private
  def download(url, redirects_left)
    uri = parse(url)
    return nil unless uri.is_a?(URI::HTTP)

    response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.is_a?(URI::HTTPS), max_retries: 0,
      open_timeout: TIMEOUT, read_timeout: TIMEOUT) { |http| http.get(uri.request_uri) }

    if response.is_a?(Net::HTTPRedirection) && redirects_left.positive?
      return download(URI.join(uri, response['location']).to_s, redirects_left - 1)
    end
    return nil if GONE_STATUSES.include?(response.code)
    raise FailedError, "Avatar host responded #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    response.body
  end

  def parse(url)
    URI.parse(url)
  rescue URI::InvalidURIError
    nil
  end
end
