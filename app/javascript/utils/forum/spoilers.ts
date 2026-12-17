import i18n from '@/i18n/i18n'

/**
 * A post has two kinds of spoiler. A <details> block is a collapsed card, and
 * [spoiler]...[/spoiler] is text blurred until the reader clicks it. The
 * server renders both (Markdown::RenderSpoilers for the blurred kind), and
 * these functions finish them in the browser.
 */

/**
 * Gives each <details> with no summary of its own a "Spoiler" summary. The
 * browser's own summary can't be styled, so without one the spoiler wouldn't
 * match the others. It works on the HTML, so the server renders the summary
 * too. The HTML is already scrubbed.
 */
export function addSpoilerSummaries(html: string): string {
  const summary = `<summary>${i18n.t(
    'utils/forum/spoilers.ts:spoiler'
  )}</summary>`
  return html.replace(/<details(\s[^>]*)?>(?!\s*<summary)/g, `$&${summary}`)
}

/*
 * A hidden [spoiler] is a button named "Reveal spoiler", so a screen reader
 * doesn't read out what it hides. Revealing it takes away the button, which
 * leaves its content as ordinary text.
 */

const HIDDEN_SPOILER = '.spoiler[role="button"]'

// The saved HTML is the same in every language, so each hidden spoiler gets
// its label in the reader's language here.
export function labelSpoilers(html: string): string {
  const label = escapeAttribute(i18n.t('utils/forum/spoilers.ts:revealSpoiler'))
  return html.replace(
    /<(span|div) class="spoiler" role="button"/g,
    (wrapper) => `${wrapper} aria-label="${label}"`
  )
}

// The hidden spoiler that an element is in, if any. MarkdownContent shows the
// site's "Click to reveal" tooltip on it.
export function hiddenSpoilerAt(
  target: EventTarget | null
): HTMLElement | null {
  return target instanceof Element
    ? target.closest<HTMLElement>(HIDDEN_SPOILER)
    : null
}

function escapeAttribute(text: string): string {
  return text
    .replace(/&/g, '&amp;')
    .replace(/"/g, '&quot;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
}

function reveal(spoiler: Element) {
  spoiler.removeAttribute('role')
  spoiler.removeAttribute('tabindex')
  spoiler.removeAttribute('aria-label')
}

// Reveals the spoiler that was clicked, and says whether there was one, so the
// click doesn't also follow a link or open a quote.
export function handleSpoilerClick(target: EventTarget | null): boolean {
  const spoiler =
    target instanceof Element ? target.closest(HIDDEN_SPOILER) : null
  if (!spoiler) {
    return false
  }
  reveal(spoiler)
  return true
}

// Enter and Space reveal a focused spoiler, as they would press a button.
export function handleSpoilerKey(event: {
  key: string
  target: EventTarget | null
  preventDefault: () => void
}): void {
  if (event.key !== 'Enter' && event.key !== ' ') {
    return
  }
  const target = event.target
  if (target instanceof Element && target.matches(HIDDEN_SPOILER)) {
    event.preventDefault()
    reveal(target)
  }
}
