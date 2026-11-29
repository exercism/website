# Checks where the login and sign-up pages may send someone afterwards, and
# returns that location or nil. Only places on Exercism are allowed:
#
#   "/forum/t/hello/123"                     => "/forum/t/hello/123"
#   "https://exercism.org/forum/t/hello/123" => "/forum/t/hello/123"
#   "https://evil.example/"                  => nil
#   "//evil.example/"                        => nil
#
# In development, the forum's front-end runs on its own port on the same
# host, so a URL on another port of that host is kept whole:
#
#   "http://local.exercism.io:3070/forum"    => "http://local.exercism.io:3070/forum"
class User::DetermineAuthReturnLocation
  include Mandate

  initialize_with :location, :request

  def call
    return nil if uri.nil?
    return path_with_query if uri.host.nil? && uri.scheme.nil?
    return nil unless %w[http https].include?(uri.scheme)
    return nil unless uri.host == request.host
    return path_with_query if uri.port == request.port
    return uri.to_s if Rails.env.development?

    nil
  end

  private
  memoize
  def uri
    value = location.to_s
    return nil if value.blank? || value.length > MAX_LENGTH

    # Browsers treat "//host" and "/\host" as other sites.
    return nil if value.start_with?("//", "/\\")
    return nil if value.match?(/[\\\s]/)

    parsed = URI.parse(value)
    return nil if parsed.host.nil? && !value.start_with?("/")

    parsed
  rescue URI::InvalidURIError
    nil
  end

  def path_with_query
    path = uri.path.presence || "/"
    [path, uri.query.presence && "?#{uri.query}", uri.fragment.presence && "##{uri.fragment}"].compact.join
  end

  MAX_LENGTH = 2000
  private_constant :MAX_LENGTH
end
