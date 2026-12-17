const MAX_LENGTH = 280

const ENTITIES: Record<string, string> = {
  '&lt;': '<',
  '&gt;': '>',
  '&quot;': '"',
  '&#39;': "'",
  '&nbsp;': ' ',
  '&amp;': '&',
}

/**
 * The start of a post as plain text, without the passages it quotes or its
 * spoilers. It uses no DOM, because the server renders it too. The result is
 * text, never HTML, so only show it as a React child.
 */
export function excerptFromHtml(html: string, maxLength = MAX_LENGTH): string {
  const text = removeSpoilers(html)
    .replace(/<blockquote[\s\S]*?<\/blockquote>/g, ' ')
    .replace(/<p>(?:<[^>]+>)?@?[\w-]+(?:<\/[^>]+>)? wrote:<\/p>/g, ' ')
    .replace(/<\/(?:p|li|h\d|pre|div|td|th|summary)>|<br\s*\/?>/g, ' ')
    // Tags and entities go in one pass, so an entity like &lt; never turns
    // back into a tag.
    .replace(/<[^>]*>|&(?:lt|gt|quot|#39|nbsp|amp);/g, (match) =>
      match.startsWith('<') ? '' : ENTITIES[match]
    )
    .replace(/\s+/g, ' ')
    .trim()
  if (text.length <= maxLength) {
    return text
  }
  return `${text.slice(0, maxLength - 1).replace(/\s+\S*$/, '')}…`
}

const SPOILER_START = /<(span|div)\b[^>]*\bclass="spoiler"[^>]*>/
const TAG = /<(\/?)(span|div)\b[^>]*>/g

// Removes each spoiler, with everything in it. A spoiler can hold spans and
// divs of its own (another spoiler, a mention), so the tags are counted to
// find the one that closes it.
function removeSpoilers(html: string): string {
  let rest = html
  let result = ''
  for (
    let start = SPOILER_START.exec(rest);
    start;
    start = SPOILER_START.exec(rest)
  ) {
    const name = start[1]
    result += rest.slice(0, start.index)
    TAG.lastIndex = start.index + start[0].length
    let depth = 1
    let end = rest.length
    for (let tag = TAG.exec(rest); tag; tag = TAG.exec(rest)) {
      if (tag[2] !== name) {
        continue
      }
      depth += tag[1] === '/' ? -1 : 1
      if (depth === 0) {
        end = tag.index + tag[0].length
        break
      }
    }
    result += ' '
    rest = rest.slice(end)
  }
  return result + rest
}
