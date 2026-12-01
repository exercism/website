import React from 'react'
import { createInertiaApp, http, router } from '@inertiajs/react'
import { initSentry } from '@/utils/sentry'
import { PageProvider } from '@/inertia/PageProvider'
import { updateCsrfMetaTag, withCsrfToken } from '@/inertia/csrf'

if (typeof window !== 'undefined') {
  initSentry()
  http.onRequest(withCsrfToken)
  router.on('navigate', (event) => updateCsrfMetaTag(event.detail.page))
}

// The Inertia Vite plugin turns `pages` into a resolver, so a controller's
// `render inertia: "About/Show"` loads pages/About/Show.tsx.
createInertiaApp({
  pages: '../pages',
  strictMode: true,
  withApp: (app) => <PageProvider>{app}</PageProvider>,
})
