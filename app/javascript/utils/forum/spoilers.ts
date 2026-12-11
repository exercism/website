import i18n from '@/i18n/i18n'

/**
 * Gives each spoiler (a <details>) with no summary of its own a "Spoiler"
 * summary. The browser's own summary can't be styled, so without one the
 * spoiler wouldn't match the others. It works on the HTML, so the server
 * renders the summary too. The HTML is already scrubbed.
 */
export function addSpoilerSummaries(html: string): string {
  const summary = `<summary>${i18n.t(
    'utils/forum/spoilers.ts:spoiler'
  )}</summary>`
  return html.replace(/<details(\s[^>]*)?>(?!\s*<summary)/g, `$&${summary}`)
}
