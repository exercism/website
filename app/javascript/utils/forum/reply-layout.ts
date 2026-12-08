/**
 * How the docked composer shows the preview: beside the text (split), or behind
 * Markdown and Preview tabs. It is kept in localStorage, so the dock opens the same
 * way next time. A narrow screen always has the tabs.
 */
export type ReplyLayout = 'split' | 'tabs'

const STORAGE_KEY = 'forum:reply-layout'

export function loadReplyLayout(): ReplyLayout {
  try {
    return localStorage.getItem(STORAGE_KEY) === 'tabs' ? 'tabs' : 'split'
  } catch {
    // Storage can be unavailable (private mode).
    return 'split'
  }
}

export function saveReplyLayout(layout: ReplyLayout): void {
  try {
    localStorage.setItem(STORAGE_KEY, layout)
  } catch {
    // Storage can be unavailable. The choice then lasts for this reply only.
  }
}

// Side by side, the text's share of the width, in percent. The user sets it by
// dragging the line between the text and the preview.
export const DEFAULT_WRITE_WIDTH = 50
const MIN_WRITE_WIDTH = 30
const WIDTH_KEY = 'forum:reply-write-width'

export function clampWriteWidth(width: number): number {
  return Math.min(Math.max(width, MIN_WRITE_WIDTH), 100 - MIN_WRITE_WIDTH)
}

export function loadWriteWidth(): number {
  try {
    const saved = Number(localStorage.getItem(WIDTH_KEY))
    return saved > 0 ? clampWriteWidth(saved) : DEFAULT_WRITE_WIDTH
  } catch {
    return DEFAULT_WRITE_WIDTH
  }
}

export function saveWriteWidth(width: number): void {
  try {
    localStorage.setItem(WIDTH_KEY, String(Math.round(width)))
  } catch {
    // Storage can be unavailable. The width then lasts for this reply only.
  }
}
