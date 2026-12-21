import { marked } from 'marked'

const HTML_ESCAPES: Record<string, string> = {
  '&': '&amp;',
  '<': '&lt;',
  '>': '&gt;',
  '"': '&quot;',
  "'": '&#39;',
}

function escapeHtml(text: string): string {
  return text.replace(/[&<>"']/g, (char) => HTML_ESCAPES[char])
}

// Assistant content is model output relayed by the proxy, so it is untrusted.
// marked passes raw HTML through by default, which would let a crafted response
// inject markup into the editor. Overriding the block and inline `html`
// renderers to escape their source neutralises that while leaving every other
// markdown feature (including blockquotes and autolinks, which a naive
// pre-escape of `<`/`>` would break) working normally.
const renderer = {
  html({ text }: { text: string }): string {
    return escapeHtml(text)
  },
}

// The assistant writes math as LaTeX between dollar signs. Each expression
// becomes the TeX in the elements that utils/forum/math.ts draws with KaTeX:
// a <pre data-math="display"> for $$...$$ on its own lines, and a
// <code data-math="inline"> for $...$ (or $$...$$) within a line.
//
// Prices and shell variables also use dollar signs. So the opening $ of inline
// math has no space after it, and the closing $ has no space before it and is
// followed by a space, punctuation or the end of the line. "$5 and $10" and
// "$HOME/$USER" stay as text. Code spans and code blocks are tokenised on
// their own, so their dollar signs are never math.
const INLINE_MATH =
  /^(\${1,2})(?![\s$])((?:\\.|[^\\\n$])+?)(?<!\s)\1(?=[\s.,:;!?)\]]|$)/
const BLOCK_MATH = /^ {0,3}\$\$((?:\\[\s\S]|[^\\$])+?)\$\$ *(?:\n+|$)/

type MathToken = { type: string; raw: string; text: string }

const blockMath = {
  name: 'blockMath',
  level: 'block' as const,
  // Lets $$ on a new line end the paragraph before it.
  start(src: string): number | undefined {
    const match = /\n {0,3}\$\$/.exec(src)
    if (match && BLOCK_MATH.test(src.slice(match.index + 1))) {
      return match.index + 1
    }
  },
  tokenizer(src: string): MathToken | undefined {
    const match = BLOCK_MATH.exec(src)
    if (match) {
      return { type: 'blockMath', raw: match[0], text: match[1].trim() }
    }
  },
  renderer({ text }: MathToken): string {
    return `<pre data-math="display">${escapeHtml(text)}</pre>\n`
  },
}

const inlineMath = {
  name: 'inlineMath',
  level: 'inline' as const,
  start(src: string): number | undefined {
    for (let i = src.indexOf('$'); i !== -1; i = src.indexOf('$', i + 1)) {
      const opensMath = i === 0 || /[\s(]/.test(src[i - 1])
      if (opensMath && INLINE_MATH.test(src.slice(i))) {
        return i
      }
    }
  },
  tokenizer(src: string): MathToken | undefined {
    const match = INLINE_MATH.exec(src)
    if (match) {
      return { type: 'inlineMath', raw: match[0], text: match[2] }
    }
  },
  renderer({ text }: MathToken): string {
    return `<code data-math="inline">${escapeHtml(text)}</code>`
  },
}

marked.use({
  gfm: true,
  breaks: true,
  renderer,
  extensions: [blockMath, inlineMath],
})

export function renderMarkdown(content: string): string {
  return marked.parse(content, { async: false }) as string
}
