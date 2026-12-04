import { useEffect, useState } from 'react'

// Whether a CSS media query matches, kept up to date as it changes (a window
// resized, a phone turned on its side). The first render already has the
// right answer, so a layout chosen with it doesn't flash the wrong one first.
export function useMediaQuery(query: string): boolean {
  const [matches, setMatches] = useState(
    () => typeof window !== 'undefined' && window.matchMedia(query).matches
  )

  useEffect(() => {
    const media = window.matchMedia(query)
    const onChange = () => setMatches(media.matches)

    onChange()
    media.addEventListener('change', onChange)

    return () => media.removeEventListener('change', onChange)
  }, [query])

  return matches
}
