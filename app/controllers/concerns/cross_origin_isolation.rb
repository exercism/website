# Opts an action in to cross-origin isolation, which is what unlocks
# SharedArrayBuffer (and the Atomics built on it) in the browser.
#
# Both headers are needed - the browser only flips crossOriginIsolated once it
# has seen COOP and COEP together.
#
# COEP is `require-corp` rather than `credentialless` because Safari does not
# support `credentialless` at all, and an isolated page has to work everywhere.
# The cost is that `require-corp` is strict: every cross-origin subresource must
# carry Cross-Origin-Resource-Policy or be CORS-fetched, and anything that does
# not is blocked outright rather than fetched without credentials. Our assets
# host sends CORP (see response_header_rules.tf in the terraform repo), but a
# third-party script or an image in a user's markdown will not, and will fail.
#
# That is why only the editors for the tracks that run their tests in the
# browser on a wasm kernel use this (see Track#client_side_test_runner?).
#
# Cross-origin iframes are strict under both values: the embedded document must
# send its own COEP, or the element must carry the `credentialless` attribute.
# See VimeoEmbed.tsx.
#
# IMPORTANT: these headers only do anything on a real browser navigation. A
# Turbo or Inertia visit swaps the page inside the existing document, so the
# document keeps whatever isolation it was loaded with. Any action using this
# must therefore make both do a full page load. The Inertia layout's
# turbo-visit-control tag handles Turbo, and cross_origin_isolate! answers an
# Inertia visit with a 409, which tells Inertia to load the URL in full.
module CrossOriginIsolation
  extend ActiveSupport::Concern

  private
  def cross_origin_isolate!
    return inertia_location(request.original_url) if request.inertia?

    response.set_header("Cross-Origin-Opener-Policy", "same-origin")
    response.set_header("Cross-Origin-Embedder-Policy", "require-corp")
  end
end
