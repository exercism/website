import { useEffect, useState } from 'react'

// False on the server and in the browser's first render, which hydrates the
// server's HTML, and true once the page has mounted. A page renders the same
// thing on both sides until this turns true, then swaps in parts that only
// work in the browser.
export function useHydrated(): boolean {
  const [hydrated, setHydrated] = useState(false)

  useEffect(() => setHydrated(true), [])

  return hydrated
}
