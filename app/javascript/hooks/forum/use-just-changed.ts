import { useEffect, useRef, useState } from 'react'

const CHANGED_MS = 1800

// True for a moment after the value changes, and not when the page loads. For
// confirming that a change was saved.
export function useJustChanged(value: boolean, ms = CHANGED_MS): boolean {
  const [changed, setChanged] = useState(false)
  const last = useRef(value)

  useEffect(() => {
    if (last.current === value) {
      return
    }
    last.current = value
    setChanged(true)
    const timer = setTimeout(() => setChanged(false), ms)
    return () => clearTimeout(timer)
  }, [value, ms])

  return changed
}
