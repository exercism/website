import { useState, useEffect } from 'react'
import { debounce } from '@/utils/debounce'
import resolveConfig from 'tailwindcss/resolveConfig'
import tailwindConfig from '../../../tailwind.config'

// @ts-ignore: tailwind.config.js has no type declarations
const twConfig = resolveConfig(tailwindConfig)
// @ts-ignore: the resolved theme types screens.lg loosely, not as a string
const lgBreakpoint = Number(twConfig?.theme?.screens?.lg.replace('px', ''))

export type UseWindowSizeResult = {
  isBelowLgWidth: boolean
  windowSize: Record<'width' | 'height', number>
}

export function useWindowSize(): UseWindowSizeResult {
  const [windowSize, setWindowSize] = useState({
    width: window.innerWidth,
    height: window.innerHeight,
  })

  useEffect(() => {
    const handleResize = debounce(() => {
      setWindowSize({
        width: window.innerWidth,
        height: window.innerHeight,
      })
    }, 300)

    window.addEventListener('resize', handleResize)

    return () => window.removeEventListener('resize', handleResize)
  }, [])

  return { windowSize, isBelowLgWidth: windowSize.width <= lgBreakpoint }
}
