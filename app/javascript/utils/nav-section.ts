import { removeLocale } from './inertia-paths'

// Which of the site header's sections each page is in, by the start of its path
// without any locale prefix. The names match data-section in site_header.rb.
const SECTIONS: [string, RegExp][] = [
  ['learn', /^\/(dashboard|tracks|exercises|journey|favorites)(\/|$)/],
  ['discover', /^\/(community|forum|perks)(\/|$)/],
  ['contribute', /^\/(contributing|mentoring|docs|localization)(\/|$)/],
  ['more', /^\/(about|donate|settings\/github_syncer)(\/|$)/],
  ['insiders', /^\/insiders(\/|$)/],
]

export function sectionFor(pathname: string): string | null {
  const path = removeLocale(pathname)
  return SECTIONS.find(([, pattern]) => pattern.test(path))?.[0] ?? null
}

// Marks the section in the header. The browser does this because the signed-out
// header is cached for every page, and Turbo leaves the header in place when it
// moves between pages.
function markSection(): void {
  const current = sectionFor(window.location.pathname)
  document
    .querySelectorAll<HTMLElement>('#site-header [data-section]')
    .forEach((element) => {
      element.classList.toggle('current', element.dataset.section === current)
    })
}

export function initNavSection(): void {
  const events = [
    'DOMContentLoaded',
    'turbo:load',
    'turbo:frame-load',
    'inertia:navigate',
  ]
  events.forEach((event) => document.addEventListener(event, markSection))
  markSection()
}
