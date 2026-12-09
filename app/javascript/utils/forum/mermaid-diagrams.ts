import type { Mermaid, MermaidConfig } from 'mermaid'
import {
  getExplicitTheme,
  getThemeFromClassList,
} from '@/hooks/use-theme-observer/utils'
import i18n from '@/i18n/i18n'
import { pageLocale } from '@/utils/page-locale'

/**
 * Mermaid diagrams in posts. The server renders a ```mermaid block as an
 * ordinary code block, so readers without JavaScript see the source. In the
 * browser, after hydration, each block gets its diagram drawn under it, and
 * the source is hidden behind a "Show source" button.
 *
 * Mermaid is about 1MB, so it is loaded with a dynamic import the first time a
 * page has a diagram, and never goes in the main bundle or the composer chunk.
 */

// A huge diagram could hang the reader's tab, so each post draws at most this
// many, and the rest stay as code.
export const MAX_DIAGRAMS = 10
export const MAX_SOURCE_LENGTH = 10_000
const MAX_EDGES = 300

// Enough for every diagram on a long thread, in each theme.
const CACHE_SIZE = 100

export type DiagramClasses = Record<
  'codeBlock' | 'codeHead' | 'diagram' | 'diagramError' | 'diagramToggle',
  string
>

export type DiagramTheme = 'light' | 'sepia' | 'dark'

// The cache keeps the diagram's type, and its name is looked up as it is
// shown, so the name is in the reader's language.
type Drawing = { svg: string; diagramType: string } | { error: string }

const MERMAID_THEMES: Record<DiagramTheme, MermaidConfig['theme']> = {
  light: 'default',
  sepia: 'neutral',
  dark: 'dark',
}

// Names for the diagram types people use most. Others are called "Diagram".
const DIAGRAM_NAMES: Record<string, string> = {
  class: 'class',
  classDiagram: 'class',
  er: 'entityRelationship',
  flowchart: 'flowchart',
  'flowchart-v2': 'flowchart',
  'flowchart-elk': 'flowchart',
  gantt: 'gantt',
  gitGraph: 'gitGraph',
  journey: 'journey',
  mindmap: 'mindmap',
  pie: 'pie',
  sequence: 'sequence',
  state: 'state',
  stateDiagram: 'state',
  timeline: 'timeline',
}

function diagramName(diagramType: string): string {
  const name = DIAGRAM_NAMES[diagramType] ?? 'other'
  return i18n.t(`utils/forum/mermaid-diagrams.ts:names.${name}`)
}

function toggleLabel(state: 'shown' | 'source'): string {
  return state === 'shown'
    ? i18n.t('utils/forum/mermaid-diagrams.ts:showSource')
    : i18n.t('utils/forum/mermaid-diagrams.ts:showDiagram')
}

let mermaidModule: Promise<Mermaid> | null = null

export function loadMermaid(): Promise<Mermaid> {
  mermaidModule ??= import('mermaid').then(
    (module) => module.default,
    (error: unknown) => {
      mermaidModule = null
      throw error
    }
  )
  return mermaidModule
}

const cache = new Map<string, Drawing>()

// Mermaid keeps its settings globally, so diagrams are drawn one at a time.
let queue: Promise<unknown> = Promise.resolve()
let nextId = 0

// The site's theme, with the system theme resolved to light or dark.
export function currentDiagramTheme(): DiagramTheme {
  const theme = getThemeFromClassList()
  if (!theme) {
    return 'light'
  }
  const explicit = getExplicitTheme(
    theme,
    window.matchMedia?.('(prefers-color-scheme: dark)').matches ?? false
  )
  if (explicit === 'theme-sepia') {
    return 'sepia'
  }
  return explicit === 'theme-light' ? 'light' : 'dark'
}

// Calls `onChange` when the reader changes the site's theme, or the system
// theme changes while the site follows it.
export function watchDiagramTheme(onChange: () => void): () => void {
  let theme = currentDiagramTheme()
  const check = () => {
    const now = currentDiagramTheme()
    if (now !== theme) {
      theme = now
      onChange()
    }
  }
  const observer = new MutationObserver(check)
  observer.observe(document.body, {
    attributes: true,
    attributeFilter: ['class'],
  })
  const media = window.matchMedia?.('(prefers-color-scheme: dark)')
  media?.addEventListener?.('change', check)
  return () => {
    observer.disconnect()
    media?.removeEventListener?.('change', check)
  }
}

// The settings for every diagram. A diagram's own frontmatter or directives
// can't change the security settings, the theme or HTML labels.
function mermaidConfig(theme: DiagramTheme): MermaidConfig {
  return {
    startOnLoad: false,
    securityLevel: 'strict',
    htmlLabels: false,
    flowchart: { htmlLabels: false },
    maxTextSize: MAX_SOURCE_LENGTH,
    maxEdges: MAX_EDGES,
    suppressErrorRendering: true,
    theme: MERMAID_THEMES[theme],
    fontFamily: getComputedStyle(document.body).fontFamily || undefined,
    secure: [
      'secure',
      'securityLevel',
      'startOnLoad',
      'maxTextSize',
      'maxEdges',
      'suppressErrorRendering',
      'htmlLabels',
      'theme',
      'themeVariables',
      'themeCSS',
      'darkMode',
      'fontFamily',
    ],
  }
}

function cacheKey(source: string, theme: DiagramTheme): string {
  return `${theme}\n${source}`
}

function remember(key: string, drawing: Drawing): void {
  cache.delete(key)
  cache.set(key, drawing)
  if (cache.size > CACHE_SIZE) {
    cache.delete(cache.keys().next().value as string)
  }
}

export function drawDiagram(
  source: string,
  theme: DiagramTheme
): Promise<Drawing> {
  const key = cacheKey(source, theme)
  const cached = cache.get(key)
  if (cached) {
    return Promise.resolve(cached)
  }
  if (source.length > MAX_SOURCE_LENGTH) {
    return Promise.resolve({
      error: i18n.t('utils/forum/mermaid-diagrams.ts:tooLong', {
        maxLength: MAX_SOURCE_LENGTH.toLocaleString(pageLocale()),
      }),
    })
  }

  const drawing = queue.then(async () => {
    const mermaid = await loadMermaid()
    mermaid.initialize(mermaidConfig(theme))
    try {
      nextId += 1
      const { svg, diagramType } = await mermaid.render(
        `forum-mermaid-${nextId}`,
        source
      )
      return { svg, diagramType }
    } catch (error) {
      return { error: errorMessage(error) }
    }
  })
  queue = drawing.catch(() => undefined)
  return drawing.then((result) => {
    remember(key, result)
    return result
  })
}

function errorMessage(error: unknown): string {
  if (error instanceof Error) {
    return error.message
  }
  if (typeof error === 'object' && error && 'message' in error) {
    return String((error as { message: unknown }).message)
  }
  return String(error)
}

// The first MAX_DIAGRAMS mermaid code blocks inside `root`.
export function findDiagramSources(root: ParentNode): HTMLElement[] {
  return Array.from(
    root.querySelectorAll<HTMLElement>('pre > code.language-mermaid')
  ).slice(0, MAX_DIAGRAMS)
}

// The last drawing shown at each position in a preview. While the author
// types, it stays on screen, faded, until the new one is ready.
const lastDrawings = new WeakMap<Element, Drawing[]>()

/**
 * Draws each mermaid code block inside `root` under its source. A drawing
 * already in the cache shows at once. Any other waits `delayMs` first (so the
 * composer's preview doesn't draw on every keystroke), with the last drawing
 * at that position shown faded in the meantime. Returns a function that
 * cancels the drawings that haven't been shown yet.
 */
export function drawDiagrams(
  root: HTMLElement,
  classes: DiagramClasses,
  { delayMs = 0 }: { delayMs?: number } = {}
): () => void {
  const sources = findDiagramSources(root)
  if (sources.length === 0) {
    return () => undefined
  }

  const theme = currentDiagramTheme()
  const previous = lastDrawings.get(root) ?? []
  const shown: Drawing[] = []
  lastDrawings.set(root, shown)
  let cancelled = false
  const waiting: number[] = []

  sources.forEach((code, index) => {
    const source = code.textContent ?? ''
    const show = (drawing: Drawing, stale = false) => {
      if (cancelled || !code.isConnected) {
        return
      }
      showDrawing(code, drawing, classes, stale)
      if (!stale) {
        shown[index] = drawing
      }
    }

    const cached = cache.get(cacheKey(source, theme))
    if (cached) {
      show(cached)
      return
    }
    if (previous[index]) {
      show(previous[index], true)
    }
    const start = () => {
      drawDiagram(source, theme).then(show, () => undefined)
    }
    if (delayMs > 0) {
      waiting.push(window.setTimeout(start, delayMs))
    } else {
      start()
    }
  })

  return () => {
    cancelled = true
    waiting.forEach((timer) => clearTimeout(timer))
  }
}

function showDrawing(
  code: HTMLElement,
  drawing: Drawing,
  classes: DiagramClasses,
  stale: boolean
): void {
  const block = code.closest<HTMLElement>(`.${classes.codeBlock}`)
  const pre = code.parentElement
  if (!block || !pre) {
    return
  }

  // It goes after the source, so the Copy button still copies the source.
  let figure = block.querySelector<HTMLElement>(':scope > [data-diagram]')
  if (!figure) {
    figure = document.createElement('div')
    figure.dataset.diagram = ''
    pre.after(figure)
  }
  figure.toggleAttribute('data-stale', stale)

  if ('error' in drawing) {
    figure.className = classes.diagramError
    figure.removeAttribute('role')
    figure.removeAttribute('aria-label')
    figure.replaceChildren(
      Object.assign(document.createElement('p'), {
        textContent: i18n.t('utils/forum/mermaid-diagrams.ts:cantDraw'),
      }),
      Object.assign(document.createElement('pre'), {
        textContent: drawing.error,
      })
    )
    block.dataset.diagramState = 'error'
    block.querySelector('[data-diagram-toggle]')?.remove()
    return
  }

  figure.className = classes.diagram
  figure.setAttribute('role', 'img')
  figure.setAttribute('aria-label', accessibleName(drawing))
  figure.innerHTML = drawing.svg
  if (block.dataset.diagramState !== 'source') {
    block.dataset.diagramState = 'shown'
  }
  addToggle(block, classes)
}

// The diagram's own title (Mermaid's accTitle) if it has one, then its
// description (accDescr).
function accessibleName(drawing: { svg: string; diagramType: string }): string {
  const svg = new DOMParser().parseFromString(drawing.svg, 'image/svg+xml')
  const title = svg.querySelector('svg > title')?.textContent?.trim()
  const description = svg.querySelector('svg > desc')?.textContent?.trim()
  return [title || diagramName(drawing.diagramType), description]
    .filter(Boolean)
    .join('. ')
}

function addToggle(block: HTMLElement, classes: DiagramClasses): void {
  const head = block.querySelector<HTMLElement>(`.${classes.codeHead}`)
  if (!head || head.querySelector('[data-diagram-toggle]')) {
    return
  }
  const toggle = document.createElement('button')
  toggle.type = 'button'
  toggle.className = classes.diagramToggle
  toggle.dataset.diagramToggle = ''
  toggle.textContent = toggleLabel(
    block.dataset.diagramState === 'source' ? 'source' : 'shown'
  )
  head.querySelector('[data-copy-code]')?.before(toggle)
}

// Switches a diagram and its source, for a click on its toggle.
export function handleDiagramToggleClick(target: EventTarget): void {
  const toggle = (target as Element).closest<HTMLElement>(
    '[data-diagram-toggle]'
  )
  const block = toggle?.parentElement?.parentElement
  if (!toggle || !block) {
    return
  }
  const state = block.dataset.diagramState === 'source' ? 'shown' : 'source'
  block.dataset.diagramState = state
  toggle.textContent = toggleLabel(state)
}
