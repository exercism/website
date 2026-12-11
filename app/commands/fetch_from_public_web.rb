require "net/http"
require "ipaddr"
require "resolv"

# Makes a GET request to another site, for a URL that someone wrote in a post
# or a message, so anyone can point it at our own network. The guards:
#
# - Only http and https, on the ports 80 and 443.
# - The host is resolved here, and every address must be public. The connection
#   goes to the address that was checked, so the name can't resolve to
#   something else a moment later. A redirect gets the same checks, and there
#   are only a few of them.
# - A timeout for each step, and one for the whole fetch, from the lookup to
#   the last byte, so a server that answers slowly can't hold the job.
#
# Each subclass reads a successful response in #read (which can stop reading
# whenever it likes) and names its Accept and User-Agent headers. Any refusal
# or failure raises FetchFromPublicWeb::Error, which subclasses share.
class FetchFromPublicWeb
  include Mandate

  class Error < RuntimeError; end

  MAX_REDIRECTS = 3
  OPEN_TIMEOUT = 5
  READ_TIMEOUT = 5
  TOTAL_TIMEOUT = 15
  PORTS = [80, 443].freeze

  # Addresses that aren't on the public internet, beyond what IPAddr knows
  # about: the "this network" block, shared address space (carrier-grade NAT),
  # and the documentation and benchmarking blocks.
  NON_PUBLIC_RANGES = %w[
    0.0.0.0/8 100.64.0.0/10 192.0.0.0/24 192.0.2.0/24 198.18.0.0/15 198.51.100.0/24
    203.0.113.0/24 240.0.0.0/4 ::/128 64:ff9b::/96 100::/64 2001:db8::/32
  ].map { |range| IPAddr.new(range) }.freeze

  initialize_with :url

  def call
    Timeout.timeout(self.class::TOTAL_TIMEOUT, Error, "the download took too long") { fetch }
  rescue Timeout::Error, SocketError, SystemCallError, OpenSSL::SSL::SSLError, Net::HTTPError, Net::HTTPBadResponse,
         Net::HTTPHeaderSyntaxError, Zlib::Error, IOError => e
    raise Error, "could not download #{description} (#{e.class})"
  end

  private
  def fetch
    uri = parse(url)
    (MAX_REDIRECTS + 1).times do
      result = request(uri)
      return result unless result.is_a?(Redirect)

      uri = redirect_target(uri, result.location)
    end
    raise Error, "too many redirects"
  end

  Redirect = Struct.new(:location)
  private_constant :Redirect

  def parse(string)
    uri = URI.parse(string.to_s.strip)
    raise Error, "not an http or https URL" unless uri.is_a?(URI::HTTP) && uri.host.present?
    raise Error, "port not allowed" unless PORTS.include?(uri.port)

    uri
  rescue URI::InvalidURIError
    raise Error, "invalid URL"
  end

  def redirect_target(uri, location)
    parse(URI.join(uri, location).to_s)
  rescue URI::InvalidURIError
    raise Error, "invalid redirect"
  end

  def request(uri)
    address = public_address_for(uri.host)
    http = Net::HTTP.new(uri.host, uri.port)
    http.ipaddr = address
    http.use_ssl = uri.scheme == "https"
    http.open_timeout = OPEN_TIMEOUT
    http.read_timeout = READ_TIMEOUT

    http.start do
      http.request(Net::HTTP::Get.new(uri.request_uri, "Accept" => accept, "User-Agent" => user_agent)) do |response|
        return handle(uri, response)
      end
    end
  end

  def handle(uri, response)
    return Redirect.new(response["location"] || raise(Error, "redirect without a location")) if response.is_a?(Net::HTTPRedirection)
    raise Error, "the server answered #{response.code}" unless response.is_a?(Net::HTTPSuccess)

    read(uri, response)
  end

  def content_type_of(response) = response["content-type"].to_s.split(";").first.to_s.strip.downcase

  def public_address_for(host)
    addresses = addresses_of(host)
    raise Error, "could not resolve the host" if addresses.empty?
    raise Error, "the host is not on the public internet" unless addresses.all? { |address| public?(address) }

    addresses.first.to_s
  end

  # An address literal in the URL, such as http://127.0.0.1/ or http://[::1]/,
  # is checked as it is. A name is looked up here.
  def addresses_of(host)
    literal = host.delete_prefix("[").delete_suffix("]")
    return [IPAddr.new(literal)] if literal.match?(Resolv::IPv4::Regex) || literal.include?(":")

    Resolv.getaddresses(host).filter_map { |address| IPAddr.new(address) }
  rescue IPAddr::Error, Resolv::ResolvError
    []
  end

  def public?(address)
    address = address.native if address.ipv6? && address.ipv4_mapped?
    return false if address.private? || address.loopback? || address.link_local?
    return false if NON_PUBLIC_RANGES.any? { |range| range.family == address.family && range.include?(address) }
    return false if address.ipv4? ? address.to_i >= IPAddr.new("224.0.0.0").to_i : address.to_s.start_with?("ff")

    true
  end
end
