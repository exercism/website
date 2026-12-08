import { QueryClient } from '@tanstack/react-query'

declare global {
  interface Window {
    queryClient: QueryClient
  }
}

// Every esbuild pack on a page shares this one client, whichever pack loads
// first.
export function getQueryClient(): QueryClient {
  window.queryClient ||= new QueryClient()
  return window.queryClient
}
