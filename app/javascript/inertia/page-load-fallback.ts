// An Inertia visit is an XHR for a page's JSON. If the response isn't an
// Inertia response, such as a sign-in redirect, a 404 or the "You've gone too
// fast!" page, Inertia shows it in an overlay by default. Instead, this does a
// normal page load of the URL that was visited, so Rails renders whatever it
// renders for that URL, and the user sees the real page. A page load isn't an
// Inertia visit, so this can't loop. It covers GET visits only: writes go to
// the API (see AGENTS.md).
//
// A response that is an Inertia response, even an error, is left to Inertia.

let visitUrl: string | null = null

// The httpException event carries only the response, so the URL comes from the
// visit's start. A newer visit cancels an older one, so the latest start is
// the visit whose response arrives.
export function rememberVisit(event: Event): void {
  const { visit } = (event as CustomEvent<{ visit: { url: URL } }>).detail
  visitUrl = visit.url.href
}

export function handleNonInertiaResponse(event: Event): void {
  const { response } = (
    event as CustomEvent<{ response: { headers: Record<string, string> } }>
  ).detail
  if ('x-inertia' in response.headers || !visitUrl) return

  event.preventDefault()
  window.location.assign(visitUrl)
}

export function initPageLoadFallback(): void {
  document.addEventListener('inertia:start', rememberVisit)
  document.addEventListener('inertia:httpException', handleNonInertiaResponse)
}
