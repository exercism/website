import { Marked, type Tokens } from 'marked'

/**
 * Renders a post's markdown in the browser, for the composer's instant
 * preview. It follows the server (Forum::Post::RenderMarkdown) as closely as a
 * browser can: GitHub-flavoured markdown with no hard line breaks, headings
 * one level down, the same scrub, and other sites' images as links. It can't
 * look up users, so @mentions stay plain text, and footnotes stay as typed.
 * The server's HTML replaces this once the author pauses.
 */
const marked = new Marked({
  gfm: true,
  breaks: false,
  renderer: {
    // A post's # is an <h2>, as the thread title is the page's <h1>.
    heading({ tokens, depth }: Tokens.Heading) {
      const level = Math.min(depth + 1, 6)
      return `<h${level}>${this.parser.parseInline(tokens)}</h${level}>\n`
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
    ;[...element.attributes].forEach((attr) => {
      if (!allowed(name, attr.name, attr.value)) {
        element.removeAttribute(attr.name)
      }
    })
    if (name === 'img') {
      linkRemoteImage(element as HTMLImageElement)
    }
  })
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
