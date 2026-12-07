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
 * The start of a post as plain text, without the passages it quotes. It uses no
 * DOM, because the server renders it too. The result is text, never HTML, so
 * only show it as a React child.
 */
export function excerptFromHtml(html: string, maxLength = MAX_LENGTH): string {
  const text = html
    .replace(/<blockquote[\s\S]*?<\/blockquote>/g, ' ')
    .replace(/<p>(?:<[^>]+>)?@[\w-]+(?:<\/[^>]+>)? wrote:<\/p>/g, ' ')
    .replace(/<\/(?:p|li|h\d|pre|div|td|th|summary)>|<br\s*\/?>/g, ' ')
    .replace(/<[^>]*>/g, '')
    .replace(/&(?:lt|gt|quot|#39|nbsp|amp);/g, (entity) => ENTITIES[entity])
    .replace(/\s+/g, ' ')
    .trim()
  if (text.length <= maxLength) {
    return text
  }
  return `${text.slice(0, maxLength - 1).replace(/\s+\S*$/, '')}…`
}
