import React, { useEffect, useState } from 'react'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { ErrorBoundary, chunkErrorFallback } from '@/utils/sentry'

// Wraps every Inertia page in what the existing React components expect to
// find above them, as utils/react-bootloader.tsx does for the esbuild islands.
//
// The query client is this React tree's own. The esbuild packs on the same
// page keep window.queryClient, which this copy of React can't share.
export function PageProvider({
  children,
}: {
  children: React.ReactNode
}): JSX.Element {
  const [queryClient] = useState(() => new QueryClient())

  // Once React has rendered the page, the layout's spinner (see
  // inertia-loader.css) has done its job, so it leaves the page.
  useEffect(() => document.querySelector('.c-inertia-loader')?.remove(), [])

  return (
    <QueryClientProvider client={queryClient}>
      <ErrorBoundary fallback={chunkErrorFallback}>{children}</ErrorBoundary>
    </QueryClientProvider>
  )
}
