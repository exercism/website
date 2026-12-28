jest.mock('@sentry/react', () => ({ captureException: jest.fn() }))

import * as Sentry from '@sentry/react'
import { reportHydrationError } from '@/inertia/report-hydration-error'

test('the first hydration mismatch of a page load goes to Sentry with its page and locale', () => {
  jest.spyOn(console, 'error').mockImplementation(() => {})
  document.head.innerHTML = '<meta name="exercism-locale" content="fr">'
  const first = new Error('Hydration failed')

  reportHydrationError(
    first,
    { componentStack: 'at Post' },
    'Forum/Threads/Show'
  )
  reportHydrationError(new Error('Again'), {}, 'Forum/Threads/Show')

  expect(Sentry.captureException).toHaveBeenCalledTimes(1)
  expect(Sentry.captureException).toHaveBeenCalledWith(first, {
    level: 'warning',
    tags: { inertia_component: 'Forum/Threads/Show', locale: 'fr' },
    contexts: {
      hydration: { url: window.location.href, componentStack: 'at Post' },
    },
    fingerprint: ['hydration-mismatch', 'Forum/Threads/Show'],
  })
  expect(console.error).toHaveBeenCalledTimes(2)
})
