import { useRef, type KeyboardEvent, type PointerEvent } from 'react'

interface DragResizeOptions {
  size: number
  // Sets the size, held to its limits, and returns the size it set.
  resize: (size: number) => number
  // Keeps the size for next time. It runs when a drag ends and after each key.
  save: (size: number) => void
  // The size for where the pointer is.
  sizeAt: (event: PointerEvent<HTMLElement>) => number
  // How much a key changes the size. Other keys give 0.
  keyStep: (key: string) => number
}

/**
 * The handlers for a line that can be dragged to resize something, such as
 * the top of the reply dock. The pointer is captured, so the drag carries on
 * when it leaves the line, and the arrow keys resize it too.
 */
export function useDragResize({
  size,
  resize,
  save,
  sizeAt,
  keyStep,
}: DragResizeOptions) {
  const dragging = useRef(false)

  const endDrag = () => {
    dragging.current = false
    save(size)
  }

  return {
    onPointerDown: (event: PointerEvent<HTMLElement>) => {
      event.preventDefault()
      event.currentTarget.setPointerCapture(event.pointerId)
      dragging.current = true
    },
    onPointerMove: (event: PointerEvent<HTMLElement>) => {
      if (dragging.current) {
        resize(sizeAt(event))
      }
    },
    onPointerUp: endDrag,
    onPointerCancel: endDrag,
    onKeyDown: (event: KeyboardEvent<HTMLElement>) => {
      const step = keyStep(event.key)
      if (step !== 0) {
        event.preventDefault()
        save(resize(size + step))
      }
    },
  }
}
