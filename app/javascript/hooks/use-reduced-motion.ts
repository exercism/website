import { useEffect, useState } from 'react'

const QUERY = '(prefers-reduced-motion: reduce)'

// The server has no window, so a page rendered there starts with motion on
// until the effect runs in the browser.
export function useReducedMotion() {
  const [reducedMotion, setReducedMotion] = useState(
    () => typeof window !== 'undefined' && window.matchMedia(QUERY).matches
  )

  useEffect(() => {
    const media = window.matchMedia(QUERY)
    const onChange = (e) => setReducedMotion(e.matches)
    setReducedMotion(media.matches)
    media.addEventListener('change', onChange)

    return () => {
      media.removeEventListener('change', onChange)
    }
  }, [])

  return reducedMotion
}
