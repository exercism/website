class Rack::Attack::Request
  extend Mandate::Memoize

  UNKNOWN_AUTH_TOKEN_CACHE_EXPIRY = 1.minute

  # Resolving a route from middleware is best-effort. recognize_path raises
  # RoutingError for anything the router doesn't know, but it can also raise
  # other things: paths mounted outside the router (/sidekiq) blow up with
  # NoMethodError because Warden isn't in the env yet, and route constraints
  # are arbitrary code that can fail in arbitrary ways.
  #
  # Every caller treats nil as "no route", so rescuing broadly is the safe
  # behaviour. The alternative is a throttle definition raising inside
  # middleware, which 500s the request before it ever reaches the app.
  memoize
  def routed_to
    route = Rails.application.routes.recognize_path(normalised_path, { method: request_method })
    "#{route[:controller]}##{route[:action]}"
  rescue StandardError
    nil
  end

  # The router treats repeated slashes as one, so the path checks below
  # do the same.
  memoize
  def normalised_path = path.squeeze("/")

  # Calls to the same route with different params share one count.
  # If we know the user, we count per user, so people on a shared IP don't share a count.
  # Otherwise we count per client_ip, because ip can be a Cloudflare address shared by many users.
  def throttle_key
    "#{routed_to}|#{request_method}|#{user_id ? "user:#{user_id}" : client_ip}"
  end

  # Moderators have no per-token limits on the forum's endpoints, because
  # they are trusted and the forum's automation acts as one. The token is only
  # looked up for forum routes, so no other request pays for it.
  memoize
  def forum_moderator?
    return false unless http_auth_token && routed_to&.start_with?('api/forum/')

    # One query loads the user with the roles from their data. A token is
    # unique, and with a LIMIT, eager_load would add a second query.
    user = User.eager_load(:data).joins(:auth_tokens).merge(User::AuthToken.active).
      where(user_auth_tokens: { token: http_auth_token }).to_a.first
    Forum.moderator?(user)
  end

  def http_auth_token
    auth_header = env['HTTP_AUTHORIZATION']
    auth_header&.match(/^Bearer\s+(.+)$/)&.captures&.first
  end

  # In production we sit behind Cloudflare and then an ALB, which means the
  # X-Forwarded-For chain can resolve to a Cloudflare PoP address rather than
  # the real client. Throttling on that would throttle everyone behind the PoP.
  # CF-Connecting-IP is always set by Cloudflare and is always the true client IP.
  # It's only absent in local/test, where we fall back to req.ip.
  def client_ip
    env['HTTP_CF_CONNECTING_IP'].presence || ip
  end

  # Rack::Attack is middleware, so Devise's user_signed_in? isn't available.
  # The _exercism_user_id cookie is set for every signed-in user (see
  # ApplicationController#set_user_id_cookie) and is the same signal our
  # Cloudflare cache rules use to bypass the cache for logged-in users.
  # Rails signs this cookie, so checking the signature stops a forged cookie from counting.
  # The check needs only the app's secret, so it loads no session and makes no query.
  def signed_in?
    ActionDispatch::Request.new(env).cookie_jar.signed[:_exercism_user_id].present?
  end

  def rate_limit_multiplier = User::DetermineRateLimitMultiplier.(user_id:)

  # A client can't forge either source: a token must exist in the database,
  # and Rails encrypts and signs the session cookie. Rack::Attack runs after the
  # session and Warden middleware, so reading the session costs no query.
  memoize
  def user_id
    return user_id_for_auth_token if http_auth_token.present?

    session_user_id
  end

  # Warden stores the signed-in user in the session as [[id], salt].
  def session_user_id
    key = env['rack.session']&.[]('warden.user.user.key')
    key.first.first if key.is_a?(Array) && key.first.is_a?(Array)
  end

  # We cache an unknown token as nil for a minute, so a flood of made-up tokens costs at most
  # one query per token per minute. fetch caches nil, and the block sets the expiry once it
  # knows whether the token exists. We hash the token so tokens aren't stored in the cache.
  def user_id_for_auth_token
    Rails.cache.fetch(auth_token_cache_key) do |_key, options|
      User::AuthToken.active.where(token: http_auth_token).pick(:user_id).tap do |id|
        options.expires_in = id ? User::DetermineRateLimitMultiplier::CACHE_EXPIRY : UNKNOWN_AUTH_TOKEN_CACHE_EXPIRY
      end
    end
  end

  def auth_token_cache_key = "rate-limit-token-user:#{Digest::SHA256.hexdigest(http_auth_token)}"
end

Rack::Attack.throttled_response_retry_after_header = true

# Exempt verified search engine crawlers from all throttling, so that indexing
# is never collateral damage of a limit aimed at everything else.
#
# The X-Search-Engine header is set by a Cloudflare transform rule, which
# decides which crawlers we want to exempt. We deliberately do no user-agent
# matching here: a user agent is just a header and anyone can claim to be a
# search engine, so only Cloudflare - which verifies crawlers by IP ownership
# and reverse DNS - can answer this. Changing which engines are exempt is a
# change to that rule, not to this file.
#
# The header is trustworthy because:
# - The ALB security group only accepts traffic on 443 from Cloudflare's IP
#   ranges, so requests cannot reach us without passing through Cloudflare.
# - The transform rule *always* sets the header (to "false" when unverified),
#   so a client-supplied value can never survive to the origin.
Rack::Attack.safelist("verified search engines") do |req|
  req.env['HTTP_X_SEARCH_ENGINE'] == 'true'
end

# These endpoints are cheap to request and expensive to serve, and are
# enumerable: there is one URL per exercise, one per submission, and one per
# user handle, so anything walking the site systematically can pull an
# unbounded number of them. Cap unauthenticated access per-IP per-day. The
# limit is far above what any person browsing the site would reach.
CRAWLED_EXERCISE_PATH = %r{\A/tracks/[^/]+/exercises/[^/]+(/|\z)}
Rack::Attack.throttle("Unauthenticated crawling of expensive endpoints", limit: 500, period: 1.day) do |req|
  next unless req.get?
  next if req.signed_in?

  # Only resolve the route for the API endpoints, and only once we know the
  # path is in the right namespace: recognize_path walks the whole route set,
  # which is far too expensive to pay on every unauthenticated GET.
  matches = req.normalised_path.match?(CRAWLED_EXERCISE_PATH) ||
            (req.normalised_path.starts_with?('/api/v2/solutions') && req.routed_to == 'api/solutions/submission_files#index') ||
            (req.normalised_path.starts_with?('/api/v2/profiles') && req.routed_to == 'api/profiles/solutions#index')
  next unless matches

  "unauthenticated-crawl|#{req.client_ip}"
end

# The forum bar's search dropdown sends a request as someone types, so people
# on a shared network share this limit.
Rack::Attack.throttle('API - forum quick search', limit: 90, period: 1.minute) do |req|
  next unless req.get?
  next unless req.normalised_path.starts_with?('/api/v2/forum/search/quick')

  req.client_ip
end

# The search page's advanced panel loads a track's exercises when a visitor picks
# a track, signed in or not, so the endpoint is limited for each IP address.
Rack::Attack.throttle('API - forum track exercises', limit: 60, period: 1.minute) do |req|
  next unless req.get?
  next unless req.routed_to == 'api/forum/tracks/exercises#index'

  req.client_ip
end

FORUM_DELETE_ROUTES = %w[api/forum/threads#destroy api/forum/posts#destroy api/forum/threads/resolutions#destroy].freeze

api_non_get_limit_proc = proc do |req|
  next 4 if req.post? && req.routed_to == 'api/iterations#create'
  next 12 if req.post? && req.routed_to == 'api/solutions/submissions#create'
  next 30 if req.post? && req.routed_to == 'api/markdown#parse'
  next 30 if req.patch? && req.routed_to == 'api/mentoring/testimonials#reveal'
  next 30 if req.patch? && req.routed_to == 'api/tracks/trophies#reveal'
  next 20 if req.patch? && req.routed_to == 'api/reputation#mark_as_seen'
  next 20 if req.patch? && req.routed_to == 'api/settings/user_preferences#update'
  next 30 if req.patch? && req.routed_to == 'api/settings/communication_preferences#update'
  next 100 if req.post? && req.routed_to == 'api/unsubscribe#create'
  next 8 if req.patch? && req.routed_to == 'api/settings#sudo_update'
  next 10 if req.patch? && req.routed_to == 'api/mentoring/representations#update'
  # Browser analytics events are keyed by IP, so people on a shared network
  # share this limit, and one checkout can send several events.
  next 30 if req.post? && req.routed_to == 'api/events#create'
  # A moderator who is working through the queue makes one decision every few seconds.
  next 60 if req.routed_to.to_s.starts_with?('api/moderation/')
  # Signed-out forum readers send one of these per thread they open, keyed by
  # IP, so people on a shared network share this limit.
  next 30 if req.post? && req.routed_to == 'api/forum/threads/views#create'
  # Someone may paste several images into a forum post at once. Each user
  # also has a limit over 10 minutes (see API::UploadedImagesController).
  next 20 if req.post? && req.routed_to == 'api/uploaded_images#create'
  # The forum's composer sends these as the user types.
  next 120 if req.post? && req.routed_to == 'api/forum/markdown#preview'
  next 120 if (req.put? || req.patch?) && req.routed_to == 'api/forum/drafts#update'
  # A forum reader saves how far they have read every two seconds while
  # scrolling, and may like several posts in a row.
  next 60 if req.patch? && req.routed_to == 'api/forum/threads/readings#update'
  # The forum's writes have their own per-user limits too (see
  # API::Forum::ThreadsController and the controllers beside it). Creating
  # threads and replies and editing posts stay at the default of 5.
  next 10 if req.delete? && FORUM_DELETE_ROUTES.include?(req.routed_to)
  next 10 if req.patch? && req.routed_to == 'api/forum/threads/resolutions#update'
  next 30 if req.post? && req.routed_to == 'api/forum/posts/likes#create'
  next 30 if req.delete? && req.routed_to == 'api/forum/posts/likes#destroy'
  # A conversation page saves how far its reader has read at most every two
  # seconds while they scroll, and again after a failed save.
  next 60 if req.patch? && req.routed_to == 'api/conversations/readings#update'
  # The New conversation composer sends these as the user types.
  next 120 if req.post? && req.routed_to == 'api/conversations/markdown#preview'
  # People in a conversation may send, edit or delete several messages in a row.
  next 20 if req.routed_to.to_s.starts_with?('api/conversations')

  5
end

# Rack::Attack only works out a limit for requests that its throttle counts,
# so only those requests look up the user's trust.
with_user_multiplier = ->(limit) { proc { |req| limit.(req) * req.rate_limit_multiplier } }

Rack::Attack.throttle("API - GET solution files", limit: with_user_multiplier.(proc { 20 }), period: 1.minute) do |req|
  # Sidekiq behaves differently with auth so we need this
  # else all sidekiq results will just fail
  next if req.normalised_path.starts_with?('/sidekiq')

  next unless req.get?
  next unless req.normalised_path.starts_with?('/api/v1/solutions')

  req.throttle_key
end

Rack::Attack.throttle("API - POST/PATCH/PUT/DELETE", limit: with_user_multiplier.(api_non_get_limit_proc), period: 1.minute) do |req|
  # Sidekiq behaves differently with auth so we need this
  # else all sidekiq results will just fail
  next if req.normalised_path.starts_with?('/sidekiq')

  next unless req.post? || req.patch? || req.put? || req.delete?
  next unless req.normalised_path.starts_with?('/api')
  next if req.forum_moderator?

  req.throttle_key
end

# Mail providers send one-click unsubscribes from shared server IPs, so
# the token in the URL is the useful key. We hash it so tokens aren't stored in the cache.
Rack::Attack.throttle("API - one-click unsubscribe per token", limit: 20, period: 1.minute) do |req|
  next unless req.post?
  next unless req.routed_to == 'api/unsubscribe#create'

  token = req.params['token']
  next if token.blank?

  "one-click-unsubscribe|#{Digest::SHA256.hexdigest(token)}"
end

Rack::Attack.throttle("API - export solutions", limit: with_user_multiplier.(proc { 10 }), period: 1.week) do |req|
  # Sidekiq behaves differently with auth so we need this
  # else all sidekiq results will just fail
  next if req.normalised_path.starts_with?('/sidekiq')

  next unless req.get?
  next unless req.routed_to == 'api/export_solutions#index'

  req.throttle_key
end
