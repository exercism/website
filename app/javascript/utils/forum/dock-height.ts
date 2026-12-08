import { loadSetting, saveSetting } from './local-storage'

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
  const saved = Number(loadSetting(STORAGE_KEY))
  return saved > 0
    ? clampDockHeight(saved, viewportHeight)
    : defaultDockHeight(viewportHeight)
}

export function saveDockHeight(height: number): void {
  saveSetting(STORAGE_KEY, String(Math.round(height)))
}
