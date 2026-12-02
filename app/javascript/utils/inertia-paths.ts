// Turbo can't swap in a page rendered with Inertia: it would leave the Inertia
// React app running in the background. So when a Turbo page links to one,
// this sends the browser there with a normal page load, with no Turbo fetch
// first. The paths come from the routes: a route marked `inertia: true`
// appears in the inertia-paths meta tag (see Inertia::ListRoutePaths).
//
// If the list is out of date, Turbo fetches the page and then loads it in
// full, because Inertia pages carry a turbo-visit-control "reload" meta tag.

type InertiaPaths = {
  locales: string[]
  paths: { pattern: string; localized: boolean }[]
}

export function readInertiaPaths(): InertiaPaths | null {
  const content = document
    .querySelector<HTMLMetaElement>('meta[name="inertia-paths"]')
    ?.getAttribute('content')
  if (!content) return null

  try {
    return JSON.parse(content)
  } catch {
    return null
  }
}

// True if the URL is a different page from the current one, on this site, and
// that page renders with Inertia. A locale prefix (/de/about), a query string
// and a trailing slash don't stop a path matching.
export function isInertiaUrl(
  url: string,
  current: Location | URL = window.location,
  inertiaPaths: InertiaPaths | null = readInertiaPaths()
): boolean {
  if (!inertiaPaths) return false

  const target = new URL(url, current.href)
  if (target.origin !== current.origin) return false

  // Only the hash differs, so this isn't a visit to another page.
  if (target.pathname === current.pathname && target.search === current.search)
    return false

  const withoutLocale = removeLocale(target.pathname, inertiaPaths.locales)

  return inertiaPaths.paths.some(
    ({ pattern, localized }) =>
      new RegExp(pattern).test(target.pathname) ||
      (localized && new RegExp(pattern).test(withoutLocale))
  )
}

function removeLocale(pathname: string, locales: string[]): string {
  const [, first, ...rest] = pathname.split('/')

  return locales.includes(first) ? `/${rest.join('/')}` : pathname
}

// A visit that Turbo starts itself, such as Turbo.visit() or a redirect after
// a form.
export function handleBeforeVisit(event: Event): void {
  const { url } = (event as CustomEvent<{ url: string }>).detail
  if (!isInertiaUrl(url)) return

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
