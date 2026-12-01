import React from 'react'
import { createInertiaApp } from '@inertiajs/react'
import { initSentry } from '@/utils/sentry'
import { PageProvider } from '@/inertia/PageProvider'

if (typeof window !== 'undefined') initSentry()

// The Inertia Vite plugin turns `pages` into a resolver, so a controller's
// `render inertia: "About/Show"` loads pages/About/Show.tsx.
createInertiaApp({
  pages: '../pages',
  strictMode: true,
  withApp: (app) => <PageProvider>{app}</PageProvider>,
})
