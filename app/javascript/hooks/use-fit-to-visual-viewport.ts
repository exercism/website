import { useEffect, type RefObject } from 'react'

// Keeps a full-screen, fixed element inside the part of the screen the
// visitor can actually see. When a phone's on-screen keyboard opens, the
// browser shrinks the visual viewport but leaves fixed elements sized to the
// whole screen, so anything along their bottom edge ends up under the
// keyboard. Following the visual viewport's height and offset keeps that edge
// just above the keyboard instead.
export function useFitToVisualViewport(
  ref: RefObject<HTMLElement | null>,
  enabled: boolean
): void {
  useEffect(() => {
    const element = ref.current
    const viewport = window.visualViewport
    if (!enabled || !element || !viewport) return

    const fit = () => {
      element.style.height = `${viewport.height}px`
      element.style.top = `${viewport.offsetTop}px`
    }

    fit()
    viewport.addEventListener('resize', fit)
    viewport.addEventListener('scroll', fit)

    return () => {
      viewport.removeEventListener('resize', fit)
      viewport.removeEventListener('scroll', fit)
      element.style.height = ''
      element.style.top = ''
    }
  }, [ref, enabled])
}
