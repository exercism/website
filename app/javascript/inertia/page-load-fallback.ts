// An Inertia visit is an XHR for a page's JSON. If the response isn't an
// Inertia response, such as a sign-in redirect, a 404 or the "You've gone too
// fast!" page, Inertia shows it in an overlay by default. Instead, this does a
// normal page load of the URL that was visited, so Rails renders whatever it
// renders for that URL, and the user sees the real page. A page load isn't an
// Inertia visit, so this can't loop. It covers GET visits only: writes go to
// the API (see AGENTS.md).
//
// A response that is an Inertia response, even an error, is left to Inertia.
//
// A live refresh (see live in app/inertia/page.rb) is the exception. The reader
// didn't ask for it and may be halfway through writing something, so if it
// fails, the page stays as it is until the next change refreshes it.

import type { ActiveVisit } from '@inertiajs/core'

// Follows a page's live refreshes when the page has gone, such as a forum
// thread that was deleted while someone was reading it.
export const PAGE_GONE_EVENT = 'exercism:page-gone'

type Visit = Pick<ActiveVisit, 'id' | 'url'> & Partial<ActiveVisit>

let current: Visit | null = null

// Inertia refreshes live props with an async visit that keeps the page's
// errors. The site's own reloads (router.reload) don't set preserveErrors,
// apart from one that stands in for a live refresh.
function isLiveRefresh({ async, preserveErrors }: Visit): boolean {
  return !!async && !!preserveErrors
}

// The httpException event carries only the response, so the URL comes from the
// visit's start. A newer visit cancels an older one, so the latest start is
// the visit whose response arrives.
export function rememberVisit(event: Event): void {
  const { visit } = (event as CustomEvent<{ visit: Visit }>).detail
  if (isLiveRefresh(visit)) {
    ignoreFailure(visit)
    return
  }
  current = visit
}

export function forgetVisit(event: Event): void {
  const { visit } = (event as CustomEvent<{ visit: Visit }>).detail
  if (visit.id === current?.id) {
    current = null
  }
}

export function handleNonInertiaResponse(event: Event): void {
  const { response } = (
    event as CustomEvent<{ response: { headers: Record<string, string> } }>
  ).detail
  if ('x-inertia' in response.headers || !current) return

  event.preventDefault()
  window.location.assign(current.url.href)
}

// Inertia calls these on the visit it started, and returning false stops it
// from doing anything else. If the reader is already leaving, as they are when
// they deleted the page's thread themselves, a page that has gone needs nothing.
function ignoreFailure(visit: Visit): void {
  visit.onHttpException = ({ status }: { status: number }) => {
    if (status === 404 && !current) {
      document.dispatchEvent(new CustomEvent(PAGE_GONE_EVENT))
    }
    return false
  }
  visit.onNetworkError = () => false
}

export function initPageLoadFallback(): void {
  document.addEventListener('inertia:start', rememberVisit)
  document.addEventListener('inertia:finish', forgetVisit)
  document.addEventListener('inertia:httpException', handleNonInertiaResponse)
}
