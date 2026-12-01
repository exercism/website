import { useEffect, useState, useCallback } from 'react'
import {
  useFloating,
  autoUpdate,
  offset,
  flip,
  shift,
  limitShift,
  platform,
} from '@floating-ui/react-dom'
import type { Placement, OffsetOptions } from '@floating-ui/react-dom'

export type PanelOptions = {
  placement?: Placement
  offset?: OffsetOptions
}

const DEFAULT_OPTIONS: PanelOptions = {
  placement: 'bottom-end',
  offset: 2,
}

// Popper, which we used before, ignored the text direction. Keeping that means
// `bottom-end` still lines a panel up with the button's right edge on
// right-to-left pages, so panels stay where they were.
const leftToRightPlatform = { ...platform, isRTL: () => false }

export function usePanel(options: PanelOptions = DEFAULT_OPTIONS) {
  const { placement = 'bottom', offset: offsetOptions = 0 } = options

  const [open, setOpen] = useState(false)
  const [buttonElement, setButtonElement] = useState<HTMLElement | null>(null)
  const [panelElement, setPanelElement] = useState<HTMLDivElement | null>(null)
  const { floatingStyles, update } = useFloating({
    placement,
    middleware: [
      offset(offsetOptions),
      flip(),
      shift({ limiter: limitShift() }),
    ],
    platform: leftToRightPlatform,
    elements: { reference: buttonElement, floating: panelElement },
    whileElementsMounted: autoUpdate,
  })

  const handleMouseDown = useCallback(
    (e) => {
      if (
        buttonElement?.contains(e.target) ||
        panelElement?.contains(e.target)
      ) {
        return
      }

      if (!open) {
        return
      }

      setOpen(false)
    },
    [buttonElement, open, panelElement]
  )

  useEffect(() => {
    document.addEventListener('mousedown', handleMouseDown)

    return () => {
      document.removeEventListener('mousedown', handleMouseDown)
    }
  }, [handleMouseDown])

  useEffect(() => {
    if (open) {
      update()
    }
  }, [update, open])

  return {
    open,
    setOpen,
    buttonElement,
    buttonAttributes: {
      ref: setButtonElement,
    },
    panelAttributes: {
      ref: setPanelElement,
      style: { ...floatingStyles, zIndex: 100 },
    },
  }
}
