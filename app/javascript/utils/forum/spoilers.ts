/**
 * Spoilers: [spoiler]...[/spoiler] in a post, shown blurred until the reader
 * clicks it. The server renders them (Forum::Post::RenderSpoilers), and
 * renderSpoilers does the same for the composer's instant preview, so the two
 * must change together.
 */

import i18n from '@/i18n/i18n'

const MARKER = /\[\/?spoiler\]/i
const MARKER_ONLY = /^\[(\/?)spoiler\]$/i
const SPLIT = /(\[\/?spoiler\])/i
const SKIPPED = new Set(['PRE', 'CODE'])

type MarkerType = 'open' | 'close'

// Turns the markers in rendered post HTML into spoilers. On one line they make
// an inline <span class="spoiler">. Markers in different paragraphs make a
// <div class="spoiler"> around everything from one to the other. Markers in
// code, and markers with no partner, stay as text.
export function renderSpoilers(root: Element): void {
  if (!MARKER.test(root.textContent ?? '')) {
    return
  }
  render(root)
}

// Each element's children are done first, so a paragraph's own pairs are
// inline spoilers, and only the markers left over pair across paragraphs.
function render(element: Element) {
  wrapInline(element)
  ;[...element.children].forEach((child) => {
    if (!SKIPPED.has(child.tagName)) {
      render(child)
    }
  })
  wrapBlocks(element)
}

function wrapInline(element: Element) {
  const nodes = splitMarkers(element)
  eachPair(
    nodes.map((node) => [node, markerType(node)]),
    (open, close) => {
      const span = buildWrapper('span', element.ownerDocument)
      open.before(span)
      span.append(...nodes.slice(nodes.indexOf(open) + 1, nodes.indexOf(close)))
      open.remove()
      close.remove()
    }
  )
}

function wrapBlocks(element: Element) {
  const markers = [...element.children]
    .filter((child) => child.tagName === 'P')
    .flatMap((paragraph) =>
      [...paragraph.childNodes]
        .map((node) => [node, markerType(node)] as const)
        .filter(([, type]) => type !== null)
    )
  eachPair(markers, (open, close) => wrapBlocks(wrapBlock(open, close)))
}

// Moves everything from the opening marker's paragraph to the closing
// marker's paragraph into a div. Text before the opening marker, and after the
// closing one, stays outside it in a paragraph of its own.
function wrapBlock(open: ChildNode, close: ChildNode): Element {
  const first = open.parentElement as Element
  const last = close.parentElement as Element
  moveToNewParagraph(nodesBefore(open), first, 'before')
  moveToNewParagraph(nodesAfter(close), last, 'after')
  open.remove()
  close.remove()
  stripEnds(first)
  stripEnds(last)

  const div = buildWrapper('div', first.ownerDocument)
  first.before(div)
  let node: ChildNode | null = first
  while (node) {
    const following: ChildNode | null = node.nextSibling
    div.append(node)
    if (node === last) {
      break
    }
    node = following
  }
  ;[first, last].forEach((paragraph) => {
    if (blank([...paragraph.childNodes])) {
      paragraph.remove()
    }
  })
  return div
}

function moveToNewParagraph(
  nodes: ChildNode[],
  paragraph: Element,
  position: 'before' | 'after'
) {
  if (blank(nodes)) {
    nodes.forEach((node) => node.remove())
    return
  }
  const newParagraph = paragraph.ownerDocument.createElement('p')
  newParagraph.append(...nodes)
  stripEnds(newParagraph)
  paragraph[position](newParagraph)
}

// The line breaks beside a marker go with it.
function stripEnds(paragraph: Element) {
  const first = paragraph.firstChild
  if (first?.nodeType === Node.TEXT_NODE) {
    first.textContent = (first.textContent ?? '').trimStart()
  }
  const last = paragraph.lastChild
  if (last?.nodeType === Node.TEXT_NODE) {
    last.textContent = (last.textContent ?? '').trimEnd()
  }
}

// Pairs each opening marker with its closing marker, and wraps only the
// outermost pairs. The pass over the new wrapper does the pairs inside it. A
// marker with no partner stays as text.
function eachPair(
  markers: (readonly [ChildNode, MarkerType | null])[],
  wrap: (open: ChildNode, close: ChildNode) => void
) {
  const opened: { node: ChildNode; index: number }[] = []
  const pairs: {
    from: number
    to: number
    open: ChildNode
    close: ChildNode
  }[] = []
  markers.forEach(([node, type], index) => {
    if (type === 'open') {
      opened.push({ node, index })
      return
    }
    const open = type === 'close' ? opened.pop() : undefined
    if (open) {
      pairs.push({ from: open.index, to: index, open: open.node, close: node })
    }
  })

  let lastClose = -1
  pairs
    .sort((a, b) => a.from - b.from)
    .forEach(({ from, to, open, close }) => {
      if (from < lastClose) {
        return
      }
      lastClose = to
      wrap(open, close)
    })
}

// Gives each marker its own text node, so a marker can be found by its text.
function splitMarkers(element: Element): ChildNode[] {
  ;[...element.childNodes].forEach((node) => {
    const text = node.textContent ?? ''
    if (
      node.nodeType !== Node.TEXT_NODE ||
      !MARKER.test(text) ||
      MARKER_ONLY.test(text)
    ) {
      return
    }
    const parts = text.split(SPLIT).filter((part) => part !== '')
    node.replaceWith(
      ...parts.map((part) => element.ownerDocument.createTextNode(part))
    )
  })
  return [...element.childNodes]
}

function markerType(node: ChildNode): MarkerType | null {
  if (node.nodeType !== Node.TEXT_NODE) {
    return null
  }
  const match = MARKER_ONLY.exec(node.textContent ?? '')
  if (!match) {
    return null
  }
  return match[1] === '' ? 'open' : 'close'
}

function buildWrapper(name: 'span' | 'div', doc: Document): Element {
  const wrapper = doc.createElement(name)
  wrapper.setAttribute('class', 'spoiler')
  wrapper.setAttribute('role', 'button')
  wrapper.setAttribute('tabindex', '0')
  return wrapper
}

function nodesBefore(node: ChildNode): ChildNode[] {
  const siblings = [...(node.parentNode?.childNodes ?? [])]
  return siblings.slice(0, siblings.indexOf(node))
}

function nodesAfter(node: ChildNode): ChildNode[] {
  const siblings = [...(node.parentNode?.childNodes ?? [])]
  return siblings.slice(siblings.indexOf(node) + 1)
}

function blank(nodes: ChildNode[]): boolean {
  return nodes.every(
    (node) =>
      node.nodeType === Node.TEXT_NODE && (node.textContent ?? '').trim() === ''
  )
}

/*
 * Revealing. A hidden spoiler is a button named "Reveal spoiler", so a screen
 * reader doesn't read out what it hides. Revealing it takes away the button,
 * which leaves its content as ordinary text.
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
