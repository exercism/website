/**
 * Pure text operations behind the composer's markdown editor. Each takes the
 * text and the selection, and returns the new text and selection, so the
 * editor only has to apply the result as one CodeMirror change.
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

  const trimmed = trimSelection(text, start, end)
  return wrapSelection(text, trimmed.start, trimmed.end, before, after)
}

// Markdown doesn't count "**" as closing bold after a space, so "**word **"
// isn't bold. A double-click or a drag often takes in the space after a word,
// so inline formats leave the spaces at either end of the selection outside
// their markers: "**word** ". A selection of only spaces stays as it is.
export function trimSelection(
  text: string,
  start: number,
  end: number
): { start: number; end: number } {
  let from = start
  let to = end
  while (from < to && /\s/.test(text[from])) from++
  while (to > from && /\s/.test(text[to - 1])) to--
  return from === to ? { start, end } : { start: from, end: to }
}

// Puts the selection in a fenced code block, with each fence on its own
// line. It only adds the line breaks the fences need, so turning the block off
// again gives back the text it started with.
export function wrapInCodeBlock(
  text: string,
  start: number,
  end: number
): EditResult {
  const atLineStart = start === 0 || text[start - 1] === '\n'
  const atLineEnd = end === text.length || text[end] === '\n'
  return wrapSelection(
    text,
    start,
    end,
    `${atLineStart ? '' : '\n'}\`\`\`\n`,
    `\n\`\`\`${atLineEnd ? '' : '\n'}`
  )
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
  ;({ start, end } = trimSelection(text, start, end))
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

// Text inserted here becomes part of the post, which readers see in every
// language, so it stays in English.
const DETAILS_SUMMARY = 'Summary'
const DETAILS_PLACEHOLDER = 'Hidden content'

export interface Range {
  from: number
  to: number
}

// Removes a format around the selection: everything in `outer` goes except
// `keep`. For **bold** the outer range is the whole thing and `keep` the text
// between the markers. For a link, `keep` is its text and the URL goes too.
// The selection stays on the same text, or covers all of it if it was on a
// part that went (a link's URL).
export function unwrap(
  text: string,
  outer: Range,
  keep: Range,
  start: number,
  end: number
): EditResult {
  const kept = text.slice(keep.from, keep.to)
  const newText = text.slice(0, outer.from) + kept + text.slice(outer.to)
  const inside = start >= keep.from && end <= keep.to
  const shift = keep.from - outer.from
  return {
    text: newText,
    selectionStart: inside ? start - shift : outer.from,
    selectionEnd: inside ? end - shift : outer.from + kept.length,
  }
}

export interface DetailsBlock {
  // From "<details>" to the end of "</details>".
  start: number
  end: number
  summary: string
  body: string
}

const DETAILS_TAG = /<details\b[^>]*>|<\/details>/gi
const SUMMARY = /^\s*<summary\b[^>]*>([\s\S]*?)<\/summary>/i

// The innermost <details> block around the selection, if there is one. The
// markdown parser sees its opening and closing tags as separate HTML blocks,
// so the pairs are matched here.
export function findDetailsBlock(
  text: string,
  start: number,
  end: number
): DetailsBlock | null {
  const open: { start: number; end: number }[] = []
  let found: DetailsBlock | null = null
  for (const match of text.matchAll(DETAILS_TAG)) {
    const at = match.index ?? 0
    if (!match[0].startsWith('</')) {
      open.push({ start: at, end: at + match[0].length })
      continue
    }
    const opening = open.pop()
    if (!opening || opening.start > start || at + match[0].length < end) {
      continue
    }
    // Later pairs that hold the selection are outer ones, so the first wins.
    if (!found) {
      const inner = text.slice(opening.end, at)
      const summary = SUMMARY.exec(inner)
      found = {
        start: opening.start,
        end: at + match[0].length,
        summary: summary ? summary[1].trim() : '',
        body: (summary ? inner.slice(summary[0].length) : inner).trim(),
      }
    }
  }
  return found
}

// Turns Details on or off. Off keeps the summary and the body as plain
// paragraphs, except the placeholders that Details on put there, so on then
// off gives back the text it started with.
export function toggleDetails(
  text: string,
  start: number,
  end: number
): EditResult {
  const block = findDetailsBlock(text, start, end)
  if (!block) {
    return wrapInDetails(text, start, end)
  }
  const kept = [block.summary, block.body]
    .filter(
      (part) =>
        part !== '' && part !== DETAILS_SUMMARY && part !== DETAILS_PLACEHOLDER
    )
    .join('\n\n')
  const before = text.slice(0, block.start).replace(/\n+$/, '')
  const after = text.slice(block.end).replace(/^\n+/, '')
  const joined = [before, kept, after].filter((part) => part !== '')
  const newText = joined.join('\n\n')
  const keptStart = before === '' ? 0 : before.length + 2
  return {
    text: newText,
    selectionStart:
      kept === '' ? Math.min(keptStart, newText.length) : keptStart,
    selectionEnd:
      kept === ''
        ? Math.min(keptStart, newText.length)
        : keptStart + kept.length,
  }
}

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

export interface Spoiler {
  // From "[spoiler]" to the end of "[/spoiler]".
  start: number
  end: number
  // Where the text between the markers starts and ends.
  innerStart: number
  innerEnd: number
}

const SPOILER_MARKER = /\[spoiler\]|\[\/spoiler\]/gi
const SPOILER_OPEN = '[spoiler]'
const SPOILER_CLOSE = '[/spoiler]'

// The innermost [spoiler]...[/spoiler] around the selection, if there is one.
// Markdown has no syntax for spoilers, so the markers are paired in the text.
export function findSpoiler(
  text: string,
  start: number,
  end: number
): Spoiler | null {
  const open: { start: number; end: number }[] = []
  for (const match of text.matchAll(SPOILER_MARKER)) {
    const at = match.index ?? 0
    if (!match[0].startsWith('[/')) {
      open.push({ start: at, end: at + match[0].length })
      continue
    }
    const opening = open.pop()
    if (!opening || opening.start > start || at + match[0].length < end) {
      continue
    }
    // Later pairs that hold the selection are outer ones, so the first wins.
    return {
      start: opening.start,
      end: at + match[0].length,
      innerStart: opening.end,
      innerEnd: at,
    }
  }
  return null
}

// Turns a spoiler on or off. Within a line it wraps the selection inline:
// "[spoiler]text[/spoiler]". A selection over several lines takes in the whole
// of each line, and the markers go on lines of their own, so the spoiler can
// hold paragraphs and code blocks. Off removes the markers, and the line
// breaks that on added, so on then off gives back the text it started with.
export function toggleSpoiler(
  text: string,
  start: number,
  end: number
): EditResult {
  const spoiler = findSpoiler(text, start, end)
  if (spoiler) {
    return removeSpoiler(text, spoiler, start, end)
  }
  if (!text.slice(start, end).includes('\n')) {
    const trimmed = trimSelection(text, start, end)
    return wrapSelection(
      text,
      trimmed.start,
      trimmed.end,
      SPOILER_OPEN,
      SPOILER_CLOSE
    )
  }
  const lineStart = text.lastIndexOf('\n', start - 1) + 1
  const nextBreak = text.indexOf('\n', end)
  const lineEnd = nextBreak === -1 ? text.length : nextBreak
  return wrapSelection(
    text,
    lineStart,
    lineEnd,
    `${SPOILER_OPEN}\n`,
    `\n${SPOILER_CLOSE}`
  )
}

function removeSpoiler(
  text: string,
  spoiler: Spoiler,
  start: number,
  end: number
): EditResult {
  const block =
    text[spoiler.innerStart] === '\n' && text[spoiler.innerEnd - 1] === '\n'
  const from = spoiler.innerStart + (block ? 1 : 0)
  const keep = { from, to: Math.max(from, spoiler.innerEnd - (block ? 1 : 0)) }
  const clamp = (at: number) => Math.min(Math.max(at, keep.from), keep.to)
  return unwrap(
    text,
    { from: spoiler.start, to: spoiler.end },
    keep,
    clamp(start),
    clamp(end)
  )
}

// A paste of this many lines or more is large, and the composer offers to put
// it in a code block. Code is what people paste at this length, and a few
// lines of prose won't trigger it.
export const LARGE_PASTE_LINES = 10

export function isLargePaste(pasted: string): boolean {
  return countLines(pasted) >= LARGE_PASTE_LINES
}

// Line breaks at the end don't start more lines.
export function countLines(text: string): number {
  return normalizeLineBreaks(text).replace(/\n+$/, '').split('\n').length
}

// Inserts pasted text in a fenced code block, optionally inside a spoiler,
// replacing any selection. The text goes in exactly as it was pasted. The
// fence is longer than any fence in the text, so code that holds markdown
// keeps its own fences. The block gets lines of its own, and the cursor goes
// on the line after it.
export function insertCodeBlock(
  text: string,
  start: number,
  end: number,
  pasted: string,
  { spoiler }: { spoiler: boolean }
): EditResult {
  const code = normalizeLineBreaks(pasted).replace(/\n$/, '')
  const longest = Math.max(
    0,
    ...[...code.matchAll(/^ {0,3}(`{3,})/gm)].map((match) => match[1].length)
  )
  const fence = '`'.repeat(Math.max(3, longest + 1))
  const block = `${fence}\n${code}\n${fence}`
  const rest = text.slice(end)
  const leading = start === 0 || text[start - 1] === '\n' ? '' : '\n'
  const trailing = rest.startsWith('\n') ? '' : '\n'
  const insertion =
    leading +
    (spoiler ? `${SPOILER_OPEN}\n${block}\n${SPOILER_CLOSE}` : block) +
    trailing
  // With no line break added, the cursor steps over the one already there.
  const cursor = start + insertion.length + (trailing === '' ? 1 : 0)
  return {
    text: text.slice(0, start) + insertion + rest,
    selectionStart: cursor,
    selectionEnd: cursor,
  }
}

function normalizeLineBreaks(text: string): string {
  return text.replace(/\r\n?/g, '\n')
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
// The "wrote:" line is part of the post, so it stays in English, and
// utils/forum/post-quotes.ts reads it back.
export function buildQuote(passage: string, handle: string): string {
  const quoted = passage
    .trim()
    .split('\n')
    .map((line) => `> ${line}`)
    .join('\n')
  return `@${handle} wrote:\n${quoted}\n\n`
}

// The text a reply to someone's post starts with.
export function replyMention(handle: string): string {
  return `@${handle} `
}

// Adds a quote of `handle`'s post to the reply at the cursor, as its own
// paragraph, and puts the cursor after it, so a second quote follows the first.
// If text follows, the cursor gets a line of its own, with an empty line above
// and below, so what is typed next doesn't run into that text.
// The quote names them with an @mention, so if the text is still only the
// reply's opening @mention of the same person, the quote replaces it and they
// are mentioned once.
export function addQuote(
  text: string,
  quote: string,
  handle: string,
  cursor = text.length
): EditResult {
  const isOnlyMention = text.trim() === `@${handle}`
  const before = isOnlyMention ? '' : text.slice(0, cursor).trimEnd()
  // The next line keeps its indent, which can be part of a list or code.
  const after = isOnlyMention
    ? ''
    : text.slice(cursor).replace(/^\s*(\n|$)/, '')
  const upToCursor = before === '' ? quote : `${before}\n\n${quote}`
  return {
    text: after === '' ? upToCursor : `${upToCursor}\n\n${after}`,
    selectionStart: upToCursor.length,
    selectionEnd: upToCursor.length,
  }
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

// Whether the text still has an image that is uploading.
export function hasUploadPlaceholder(text: string): boolean {
  return /!\[Uploading [^\]]* \([a-z0-9]+\)…\]\(\)/.test(text)
}
