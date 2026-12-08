import { loadSetting, saveSetting } from './local-storage'

/**
 * How the composers show the preview: beside the text (split), or behind
 * Markdown and Preview tabs. It is kept in localStorage, so they open the same
 * way next time. A narrow screen always has the tabs.
 */
export type ComposerLayout = 'split' | 'tabs'

// The keys say "reply" because the reply dock had the preview first. Renaming
// them would forget every saved choice.
const LAYOUT_KEY = 'forum:reply-layout'
const WIDTH_KEY = 'forum:reply-write-width'

export function loadComposerLayout(): ComposerLayout {
  return loadSetting(LAYOUT_KEY) === 'tabs' ? 'tabs' : 'split'
}

export function saveComposerLayout(layout: ComposerLayout): void {
  saveSetting(LAYOUT_KEY, layout)
}

// Side by side, the text's share of the width, in percent. The user sets it by
// dragging the line between the text and the preview.
export const DEFAULT_WRITE_WIDTH = 50
const MIN_WRITE_WIDTH = 30

export function clampWriteWidth(width: number): number {
  return Math.min(Math.max(width, MIN_WRITE_WIDTH), 100 - MIN_WRITE_WIDTH)
}

export function loadWriteWidth(): number {
  const saved = Number(loadSetting(WIDTH_KEY))
  return saved > 0 ? clampWriteWidth(saved) : DEFAULT_WRITE_WIDTH
}

export function saveWriteWidth(width: number): void {
  saveSetting(WIDTH_KEY, String(Math.round(width)))
}
