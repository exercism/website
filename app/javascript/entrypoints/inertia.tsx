import React, { StrictMode } from 'react'
import { createRoot, hydrateRoot } from 'react-dom/client'
import { createInertiaApp } from '@inertiajs/react'
import { initSentry } from '@/utils/sentry'
import { liveTransport } from '@/inertia/live-transport'
import { PageProvider } from '@/inertia/PageProvider'
import { initPageLoadFallback } from '@/inertia/page-load-fallback'
import { reportHydrationError } from '@/inertia/report-hydration-error'
import { DEFAULT_LOCALE, pageLocale } from '@/utils/page-locale'

if (typeof window !== 'undefined') {
  initSentry()
  initPageLoadFallback()

  // On a page in another language, load i18n and the language's catalog
  // before the first render, so components never show the keys. Leave i18n
  // out on English pages, so it stays out of the bundle every page loads.
  // Wait here, because the Vite plugin needs createInertiaApp at the top level.
  if (pageLocale() !== DEFAULT_LOCALE) {
    const { ensureLocale } = await import('@/i18n/i18n')
    await ensureLocale()
  }
}

const serverRender = import.meta.env.SSR
  ? await import('@/inertia/server-render')
  : null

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
  live: liveTransport,
  // Build the page's React tree, then hand it to the server or start it in the
  // browser. Inertia calls this in both places:
  //
  // - On the server, el is null. Return the tree, and the SSR server
  //   turns it into the page's HTML.
  // - In the browser, el is the element the page goes in. If the server sent
  //   HTML for the page, hydrate it, which attaches React to the HTML already
  //   there. Otherwise, render the page from scratch.
  //
  // Without a setup, Inertia calls hydrateRoot with no options. Write it out
  // here so hydrateRoot gets onRecoverableError, which React calls when the
  // server's HTML doesn't match the browser's first render.
  // reportHydrationError sends those mismatches to Sentry.
  setup: ({ el, App, props }) => {
    const app = (
      <StrictMode>
        <App {...props} />
      </StrictMode>
    )
    const root = (
      <PageProvider>
        {serverRender
          ? serverRender.withServerRender(app, props.initialPage)
          : app}
      </PageProvider>
    )
    if (!el) return root

    if (el.hasAttribute('data-server-rendered')) {
      hydrateRoot(el, root, {
        onRecoverableError: (error, info) =>
          reportHydrationError(error, info, props.initialPage.component),
      })
    } else {
      createRoot(el).render(root)
    }
  },
})
