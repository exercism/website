import i18nConfig from '../../../config/i18n.json'

// Turbo can't swap in a page rendered with Inertia: it would leave the
// Inertia React app running in the background. So a link from a Turbo page to
// one of these pages is a full page load, with no Turbo fetch first.
//
// Add a page's path here when it moves to Inertia. The list needn't be exact.
// A page missing from it costs one extra request, because Turbo fetches the
// page and then loads it again in full (Inertia pages carry a
// turbo-visit-control reload tag). A wrong entry costs a full page load where
// Turbo would have swapped the page in.
//
// Each entry matches a URL's pathname, without any locale prefix.
export const INERTIA_PATHS: RegExp[] = [
  /^\/about$/,
  /^\/messages(\/[^/]+)?$/,
  /^\/moderation\/(review\/(users|posts)|users|blocked_domains)$/,
  /^\/tracks\/[^/]+\/exercises\/[^/]+\/edit$/,
  /^\/admin\/experimental_editors\/[^/]+\/[^/]+$/,
  /^\/forum(\/|$)/,
]

// The prefixes that Rails puts on localized paths, such as /de/about.
const LOCALES: string[] = i18nConfig.served.filter(
  (locale) => locale !== i18nConfig.default
)

// True if the URL is a different page from the current one, on this site, and
// that page renders with Inertia. A locale prefix (/de/about), a query string
// and a trailing slash don't stop a path matching.
export function isInertiaUrl(
  url: string,
  current: Location | URL = window.location,
  paths: RegExp[] = INERTIA_PATHS
): boolean {
  const target = new URL(url, current.href)
  if (target.origin !== current.origin) return false

  // Only the hash differs, so this isn't a visit to another page.
  if (target.pathname === current.pathname && target.search === current.search)
    return false

  const pathname = removeTrailingSlash(removeLocale(target.pathname))

  return paths.some((path) => path.test(pathname))
}

export function removeLocale(pathname: string): string {
  const [, first, ...rest] = pathname.split('/')

  return LOCALES.includes(first) ? `/${rest.join('/')}` : pathname
}

// The locale prefix of a path, such as "de" for /de/forum, or null for a path
// without one.
export function pathLocale(pathname: string): string | null {
  const [, first] = pathname.split('/')

  return LOCALES.includes(first) ? first : null
}

function removeTrailingSlash(pathname: string): string {
  return pathname.length > 1 ? pathname.replace(/\/$/, '') : pathname
}

// True on a page rendered with Inertia, which carries its page data in a
// script element for Inertia to read (see layouts/inertia.html.haml).
function onInertiaPage(): boolean {
  return document.querySelector('script[data-page]') !== null
}

// A visit that Turbo starts itself, such as Turbo.visit() or a redirect after
// a form. If it goes to an Inertia page, or leaves one, the browser loads the
// page in full. Turbo can't leave an Inertia page, because swapping the body
// would leave the page's React app running under the new page. An Inertia
// page turns Turbo off for its links, but code can still call Turbo.visit(),
// as redirectTo does.
export function handleBeforeVisit(event: Event): void {
  const { url } = (event as CustomEvent<{ url: string }>).detail
  if (!onInertiaPage() && !isInertiaUrl(url)) return

  event.preventDefault()
  window.location.assign(url)
}

// A click on a link, including one that would load a turbo frame. Turbo
// leaves the click alone if this cancels the event, so the browser follows the
// link itself. Stopping the event also keeps the frame from loading the page.
export function handleLinkClick(event: Event): void {
  const { url } = (event as CustomEvent<{ url: string }>).detail
  if (!isInertiaUrl(url)) return

  event.preventDefault()
  event.stopImmediatePropagation()
}

export function initInertiaPaths(): void {
  document.addEventListener('turbo:before-visit', handleBeforeVisit)
  // In the capture phase, to run before the listener that loads frames.
  document.addEventListener('turbo:click', handleLinkClick, true)
}
