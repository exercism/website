import { useState, useEffect } from 'react'
import { debounce } from '@/utils/debounce'
// Tailwind's default lg screen, which tailwind.config.js doesn't change. It
// isn't read from that file because the file is CommonJS, which the Vite dev
// server can't import from app code, and importing it would also put the whole
// Tailwind config into the bundle for one number.
const lgBreakpoint = 1024

const currentSize = () => ({
  width: typeof window === 'undefined' ? 0 : window.innerWidth,
  height: typeof window === 'undefined' ? 0 : window.innerHeight,
})

export type UseWindowSizeResult = {
  isBelowLgWidth: boolean
  windowSize: Record<'width' | 'height', number>
}

export function useWindowSize(): UseWindowSizeResult {
  const [windowSize, setWindowSize] = useState(currentSize)

  useEffect(() => {
    // The server renders with a size of 0, so read the real size once mounted.
    setWindowSize(currentSize())
    const handleResize = debounce(() => setWindowSize(currentSize()), 300)

    window.addEventListener('resize', handleResize)

    return () => window.removeEventListener('resize', handleResize)
  }, [])

  return { windowSize, isBelowLgWidth: windowSize.width <= lgBreakpoint }
}
