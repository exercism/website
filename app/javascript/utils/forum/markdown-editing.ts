/**
 * Pure text operations behind the composer's markdown editor. Each takes the
 * text and the selection, and returns the new text and selection, so the
 * editor only has to apply the result to the textarea.
 */

export interface EditResult {
  text: string
  selectionStart: number
  selectionEnd: number
}

// Wraps the selection in `before` and `after` (**bold**, `code`). With nothing
// selected, it inserts the markers and puts the cursor between them.
export function wrapSelection(
  text: string,
  start: number,
  end: number,
  before: string,
  after = before
): EditResult {
  const selected = text.slice(start, end)
  const newText =
    text.slice(0, start) + before + selected + after + text.slice(end)
  return {
    text: newText,
    selectionStart: start + before.length,
    selectionEnd: end + before.length,
  }
}

// Turns a wrapping on or off, so a second click on Bold undoes the first.
// The markers count as already there when they sit just outside the selection
// (**|text|**, as Bold leaves it) or at the ends of it (|**text**|). With
// nothing selected between a pair (**|**), the empty pair goes.
export function toggleWrap(
  text: string,
  start: number,
  end: number,
  before: string,
  after = before
): EditResult {
  const outside =
    start >= before.length &&
    text.slice(start - before.length, start) === before &&
    text.slice(end, end + after.length) === after
  if (outside) {
    return {
      text:
        text.slice(0, start - before.length) +
        text.slice(start, end) +
        text.slice(end + after.length),
      selectionStart: start - before.length,
      selectionEnd: end - before.length,
    }
  }

  const selected = text.slice(start, end)
  const inside =
    selected.length >= before.length + after.length &&
    selected.startsWith(before) &&
    selected.endsWith(after)
  if (inside) {
    const inner = selected.slice(before.length, selected.length - after.length)
    return {
      text: text.slice(0, start) + inner + text.slice(end),
      selectionStart: start,
      selectionEnd: start + inner.length,
    }
  }

  return wrapSelection(text, start, end, before, after)
}

// Turns a link on or off. On: [text](https://) with "https://" selected, ready
// to type over. Off: a selection inside [text](url) goes back to its text.
export function toggleLink(
  text: string,
  start: number,
  end: number
): EditResult {
  const destination = /^\]\([^)\s]*\)/.exec(text.slice(end))
  if (text[start - 1] === '[' && destination) {
    return {
      text:
        text.slice(0, start - 1) +
        text.slice(start, end) +
        text.slice(end + destination[0].length),
      selectionStart: start - 1,
      selectionEnd: end - 1,
    }
  }
  const url = 'https://'
  const label = text.slice(start, end)
  const link = `[${label}](${url})`
  const urlStart = start + label.length + 3
  return {
    text: text.slice(0, start) + link + text.slice(end),
    selectionStart: label ? urlStart : start + 1,
    selectionEnd: label ? urlStart + url.length : start + 1,
  }
}

// Turns a line prefix on or off for every line in the selection ("> ", "- ").
// If every line already has it, it goes; otherwise the lines without it get it.
export function togglePrefix(
  text: string,
  start: number,
  end: number,
  prefix: string
): EditResult {
  const lineStart = text.lastIndexOf('\n', start - 1) + 1
  const nextBreak = text.indexOf('\n', end)
  const lineEnd = nextBreak === -1 ? text.length : nextBreak
  const lines = text.slice(lineStart, lineEnd).split('\n')
  const all = lines.every((line) => line.startsWith(prefix))
  const changed = lines
    .map((line) =>
      all
        ? line.slice(prefix.length)
        : line.startsWith(prefix)
        ? line
        : prefix + line
    )
    .join('\n')
  const single = lines.length === 1
  const shift = single
    ? all
      ? -prefix.length
      : changed.length - lines[0].length
    : 0
  return {
    text: text.slice(0, lineStart) + changed + text.slice(lineEnd),
    // One line keeps the cursor where it was in the text. Several lines stay
    // selected as a block.
    selectionStart: single ? Math.max(lineStart, start + shift) : lineStart,
    selectionEnd: single
      ? Math.max(lineStart, end + shift)
      : lineStart + changed.length,
  }
}

// Adds `prefix` to the start of every line in the selection ("> ", "- ").
export function prefixLines(
  text: string,
  start: number,
  end: number,
  prefix: string
): EditResult {
  const lineStart = text.lastIndexOf('\n', start - 1) + 1
  const block = text.slice(lineStart, end)
  const prefixed = block
    .split('\n')
    .map((line) => prefix + line)
    .join('\n')
  const newText = text.slice(0, lineStart) + prefixed + text.slice(end)
  return {
    text: newText,
    selectionStart: lineStart,
    selectionEnd: lineStart + prefixed.length,
  }
}

const DETAILS_SUMMARY = 'Summary'
const DETAILS_PLACEHOLDER = 'Hidden content'

// Wraps the selection, or a placeholder, in a collapsible <details> block, and
// selects the summary so the author can type over it. The blank lines inside
// let the markdown in the block still render. The block starts on its own
// line, and a blank line ends it, because markdown treats every line up to the
// next blank one as part of the HTML.
export function wrapInDetails(
  text: string,
  start: number,
  end: number
): EditResult {
  const body = text.slice(start, end).trim() || DETAILS_PLACEHOLDER
  const rest = text.slice(end)
  const leading = start === 0 || text[start - 1] === '\n' ? '' : '\n'
  const trailing =
    rest === '' || rest.startsWith('\n\n')
      ? ''
      : rest.startsWith('\n')
      ? '\n'
      : '\n\n'
  const opening = `<details><summary>`
  const block = `${opening}${DETAILS_SUMMARY}</summary>\n\n${body}\n\n</details>`
  const summaryStart = start + leading.length + opening.length
  return {
    text: text.slice(0, start) + leading + block + trailing + rest,
    selectionStart: summaryStart,
    selectionEnd: summaryStart + DETAILS_SUMMARY.length,
  }
}

// Inserts `insertion` at the cursor, replacing any selection.
export function insertAt(
  text: string,
  start: number,
  end: number,
  insertion: string
): EditResult {
  const newText = text.slice(0, start) + insertion + text.slice(end)
  const cursor = start + insertion.length
  return { text: newText, selectionStart: cursor, selectionEnd: cursor }
}

// Turns a passage from someone's post into a markdown quote that names them.
export function buildQuote(passage: string, handle: string): string {
  const quoted = passage
    .trim()
    .split('\n')
    .map((line) => `> ${line}`)
    .join('\n')
  return `@${handle} wrote:\n${quoted}\n\n`
}

// Puts a quote at the end of the text, on its own paragraph.
export function appendBlock(text: string, block: string): string {
  if (text.trim() === '') {
    return block
  }
  return `${text.replace(/\s*$/, '')}\n\n${block}`
}

// The text a reply to someone's post starts with.
export function replyMention(handle: string): string {
  return `@${handle} `
}

// Adds a quote of `handle`'s post to the reply. The quote names them with an
// @mention, so if the text is still only the reply's opening @mention of the
// same person, the quote replaces it and they are mentioned once.
export function addQuote(text: string, quote: string, handle: string): string {
  if (text.trim() === `@${handle}`) {
    return quote
  }
  return appendBlock(text, quote)
}

// Moves a reply's opening @mention to a new post's author, if the user hasn't
// written anything else yet.
export function swapReplyMention(
  text: string,
  previousHandle?: string,
  handle?: string
): string {
  const untouched =
    text.trim() === '' ||
    (previousHandle !== undefined && text.trim() === `@${previousHandle}`)
  if (!untouched) {
    return text
  }
  return handle ? replyMention(handle) : ''
}

export interface MentionQuery {
  query: string
  // Where the "@" sits in the text.
  start: number
}

// Finds the "@handle" being typed just before the cursor. The "@" must start
// the text or follow whitespace or an opening bracket, so emails don't match.
export function findMentionQuery(
  text: string,
  cursor: number
): MentionQuery | null {
  const before = text.slice(0, cursor)
  const match = /(^|[\s(])@([A-Za-z0-9_-]{0,39})$/.exec(before)
  if (!match) {
    return null
  }
  return { query: match[2], start: cursor - match[2].length - 1 }
}

// Replaces the "@partial" mention with the chosen handle and a space.
export function completeMention(
  text: string,
  mention: MentionQuery,
  cursor: number,
  handle: string
): EditResult {
  return insertAt(text, mention.start, cursor, `@${handle} `)
}

export function uploadPlaceholder(id: string, fileName: string): string {
  return `![Uploading ${fileName.replace(/[[\]]/g, '')} (${id})…]()`
}
