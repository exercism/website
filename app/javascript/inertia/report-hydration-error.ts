import * as Sentry from '@sentry/react'
import { pageLocale } from '@/utils/page-locale'

let reported = false

// Log each hydration mismatch, as React does by default, and send the first
// of a page load to Sentry with the page and locale. One broken page can make
// React recover many times.
export function reportHydrationError(
  error: unknown,
  { componentStack }: { componentStack?: string },
  component: string
): void {
  // eslint-disable-next-line no-console
  console.error(error)
  if (reported) return
  reported = true

  Sentry.captureException(error, {
    level: 'warning',
    tags: { inertia_component: component, locale: pageLocale() },
    contexts: { hydration: { url: window.location.href, componentStack } },
    fingerprint: ['hydration-mismatch', component],
  })
}
