import React from 'react'
import { createInertiaApp } from '@inertiajs/react'
import { initSentry } from '@/utils/sentry'
import { PageProvider } from '@/inertia/PageProvider'
import { initPageLoadFallback } from '@/inertia/page-load-fallback'
import { ensureLocale } from '@/i18n/i18n'

if (typeof window !== 'undefined') {
  initSentry()
  initPageLoadFallback()

  // This bundle has its own copy of i18n. On a page in another language, the
  // browser loads that language's catalog before the first render or
  // hydration, so components that call useAppTranslation never show the keys.
  // The server renders without it, and the Vite plugin needs createInertiaApp
  // as a top-level statement, so this waits here.
  await ensureLocale()
}

// Writes always go to the API. Inertia is only for GET page visits, so every
// post, patch, put or delete is a call to /api/v2 from React, never router.post
// or useForm to a Rails page controller. The API already authenticates the
// user, applies the rate limit and returns errors as JSON, so there is one path
// for writes. A write through a page controller would need its own handling of
// Inertia redirects, validation errors and non-Inertia responses, and a failed
// write can't safely be repeated as a page load the way a failed GET can.
//
// Link prefetching is deliberately off. A <Link> only prefetches when it sets
// `prefetch`, and none does. Every prefetched visit counts toward the
// 60-requests-a-minute-per-user limit in UserRateLimitConcern, so turning it
// on needs a look at that limit first.
//
// The Inertia Vite plugin turns `pages` into a resolver, so a controller's
// `render inertia: "About/Show"` loads pages/About/Show.tsx.
createInertiaApp({
  pages: '../pages',
  strictMode: true,
  withApp: (app) => <PageProvider>{app}</PageProvider>,
})
