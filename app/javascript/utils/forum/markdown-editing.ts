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
