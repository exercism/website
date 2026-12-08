/**
 * The docked composer's height, which the user sets by dragging its top edge.
 * It is kept in localStorage, so the dock opens at the same height next time.
 */

const STORAGE_KEY = 'forum:reply-dock-height'
// Room for the header, a few lines of text and the buttons.
const MIN_HEIGHT = 300
// Leaves room to see the site header above the dock.
const TOP_GAP = 96

export function defaultDockHeight(viewportHeight: number): number {
  return clampDockHeight(Math.round(viewportHeight * 0.45), viewportHeight)
}

export function clampDockHeight(
  height: number,
  viewportHeight: number
): number {
  const max = Math.max(MIN_HEIGHT, viewportHeight - TOP_GAP)
  return Math.min(Math.max(height, MIN_HEIGHT), max)
}

export function loadDockHeight(viewportHeight: number): number {
  try {
    const saved = Number(localStorage.getItem(STORAGE_KEY))
    if (saved > 0) {
      return clampDockHeight(saved, viewportHeight)
    }
  } catch {
    // Storage can be unavailable (private mode). The default height is used.
  }
  return defaultDockHeight(viewportHeight)
}

export function saveDockHeight(height: number): void {
  try {
    localStorage.setItem(STORAGE_KEY, String(Math.round(height)))
  } catch {
    // Storage can be unavailable. The height then lasts for this page only.
  }
}
