import { Marked, type Tokens, type TokenizerAndRendererExtension } from 'marked'
import { renderSpoilers } from './spoilers'

/**
 * Renders a post's markdown in the browser, for the composer's instant
 * preview. It follows the server (Forum::Post::RenderMarkdown) as closely as a
 * browser can: GitHub-flavoured markdown with no hard line breaks, headings
 * one level down, the same scrub, and other sites' images as links. It can't
 * look up users, so @mentions stay plain text, and footnotes stay as typed.
 * Spoilers get their class and attributes after the scrub, as on the server.
 * The server's HTML replaces this once the author pauses.
 */

// [math]...[/math], as Forum::Post::ExtractMath finds it. The expression
// can't contain a blank line, as on the server.
const MATH = /^\[math\]((?:(?!\n[ \t]*\n)[\s\S])*?)\[\/math\]/i

// The scrub keeps data-math only on the elements this render makes, which
// carry this render's key. A post can't mark its own HTML as math, just as
// Forum::Post::ScrubHTML removes data-math on the server.
let mathKey = ''

type MathToken = { type: 'math'; raw: string; text: string }

const math: TokenizerAndRendererExtension = {
  name: 'math',
  level: 'inline',
  start(src: string) {
    const index = src.search(/\[math\]/i)
    return index === -1 ? undefined : index
  },
  tokenizer(src: string) {
    const match = MATH.exec(src)
    if (!match || match[1].trim() === '') {
      return undefined
    }
    return { type: 'math', raw: match[0], text: match[1].trim() }
  },
  renderer(token) {
    return mathElement('code', 'inline', (token as MathToken).text)
  },
}

function mathElement(name: string, style: string, text: string): string {
  return `<${name} data-math="${style}" data-math-key="${mathKey}">${escapeHtml(
    text
  )}</${name}>`
}

function escapeHtml(text: string): string {
  return text
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
}

const marked = new Marked({
  gfm: true,
  breaks: false,
  extensions: [math],
  renderer: {
    // A post's # is an <h2>, as the thread title is the page's <h1>.
    heading({ tokens, depth }: Tokens.Heading) {
      const level = Math.min(depth + 1, 6)
      return `<h${level}>${this.parser.parseInline(tokens)}</h${level}>\n`
    },
    // Math that is a paragraph on its own is display math.
    paragraph({ tokens }: Tokens.Paragraph) {
      const content = tokens.filter(
        (token) => token.type !== 'text' || token.raw.trim() !== ''
      )
      if (content.length !== 1 || content[0].type !== 'math') {
        return false
      }
      return `${mathElement('pre', 'display', content[0].text as string)}\n`
    },
  },
})

// What Forum::Post::ScrubHTML removes and keeps.
const REMOVED_ELEMENTS = new Set([
  'form',
  'input',
  'button',
  'textarea',
  'select',
  'option',
  'iframe',
  'frame',
  'object',
  'embed',
  'script',
  'style',
  'link',
  'meta',
])
const ALLOWED_ATTRIBUTES = new Set([
  'href',
  'target',
  'rel',
  'src',
  'alt',
  'width',
  'height',
])
const LANGUAGE_CLASS = /^language-[\w+#.-]+$/
const DATETIME = /^\d{4}-\d{2}-\d{2}(T[\d:.]+(Z|[+-]\d{2}:?\d{2}))?$/
// A link or image may go to a web address, an email address, or a path on
// this site. Anything else (javascript:, data:) is dropped.
const SAFE_URL = /^(https?:|mailto:|\/|#|\.|[^:]*$)/i

export function renderPreview(markdown: string): string {
  if (markdown.trim() === '' || typeof DOMParser === 'undefined') {
    return ''
  }
  mathKey = `m${Math.random().toString(36).slice(2)}`
  const html = marked.parse(markdown, { async: false }) as string
  return scrub(html)
}

function scrub(html: string): string {
  const doc = new DOMParser().parseFromString(
    `<body>${html}</body>`,
    'text/html'
  )
  // A removed element takes its children with it, so they are skipped.
  doc.body.querySelectorAll('*').forEach((element) => {
    if (!element.isConnected) {
      return
    }
    const name = element.tagName.toLowerCase()
    if (REMOVED_ELEMENTS.has(name)) {
      element.remove()
      return
    }
    const ownMath = element.getAttribute('data-math-key') === mathKey
    ;[...element.attributes].forEach((attr) => {
      const keep =
        attr.name === 'data-math'
          ? ownMath
          : allowed(name, attr.name, attr.value)
      if (!keep) {
        element.removeAttribute(attr.name)
      }
    })
    if (name === 'img') {
      linkRemoteImage(element as HTMLImageElement)
    }
  })
  renderSpoilers(doc.body)
  return doc.body.innerHTML
}

function allowed(element: string, name: string, value: string): boolean {
  if (name === 'href' || name === 'src') {
    return SAFE_URL.test(value.trim())
  }
  if (ALLOWED_ATTRIBUTES.has(name)) {
    return true
  }
  if (name === 'class') {
    return element === 'code' && LANGUAGE_CLASS.test(value)
  }
  if (name === 'datetime') {
    return element === 'time' && DATETIME.test(value)
  }
  return false
}

// An image on another site becomes a link to it, as in a saved post, so the
// preview doesn't load it either. One with no usable address becomes its alt
// text.
function linkRemoteImage(image: HTMLImageElement) {
  const src = image.getAttribute('src') ?? ''
  let url: URL
  try {
    url = new URL(src, window.location.href)
  } catch {
    image.replaceWith(image.alt)
    return
  }
  if (url.host === window.location.host) {
    return
  }
  if (url.protocol !== 'http:' && url.protocol !== 'https:') {
    image.replaceWith(image.alt)
    return
  }
  const link = image.ownerDocument.createElement('a')
  link.href = url.toString()
  link.rel = 'nofollow'
  link.textContent = image.alt || url.toString()
  image.replaceWith(link)
}
