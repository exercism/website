import { useEffect, useState, useCallback } from 'react'
import {
  useFloating,
  autoUpdate,
  offset,
  flip,
  shift,
  limitShift,
} from '@floating-ui/react-dom'
import type { Placement, OffsetOptions } from '@floating-ui/react-dom'

export type PanelOptions = {
  placement?: Placement
  offset?: OffsetOptions
  // Whether the panel moves to the other side of its button when there isn't
  // room. A panel that doesn't stays where it is, and the page scrolls.
  flip?: boolean
}

const DEFAULT_OPTIONS: PanelOptions = {
  placement: 'bottom-end',
  offset: 2,
}

export function usePanel(options: PanelOptions = DEFAULT_OPTIONS) {
  const {
    placement = 'bottom',
    offset: offsetOptions = 0,
    flip: canFlip = true,
  } = options

  const [open, setOpen] = useState(false)
  const [buttonElement, setButtonElement] = useState<HTMLElement | null>(null)
  const [panelElement, setPanelElement] = useState<HTMLDivElement | null>(null)
  const { floatingStyles, update } = useFloating({
    placement,
    middleware: [
      offset(offsetOptions),
      ...(canFlip ? [flip()] : []),
      shift({ limiter: limitShift() }),
    ],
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
