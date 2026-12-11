import type { KatexOptions } from 'katex'
import i18n from '@/i18n/i18n'
import { pageLocale } from '@/utils/page-locale'

/**
 * Math in forum posts and private messages. The server renders each
 * [math]...[/math] as its TeX, in a <pre data-math="display"> when it is a
 * paragraph on its own and a <code data-math="inline"> otherwise
 * (Markdown::InsertMath). In the browser, after hydration, KaTeX draws each one
 * in its place.
 *
 * KaTeX, its stylesheet and its fonts are loaded the first time a page has
 * math (utils/forum/katex.ts), and never go in the main bundle or the
 * composer chunk.
 */

type Katex = typeof import('katex').default

// Long or numerous expressions could slow the reader's tab, so a post draws at
// most this many, and the rest stay as TeX. Markdown::ExtractMath applies the
// same limits on the server, so these only matter for HTML rendered before it
// did.
export const MAX_EXPRESSIONS = 20
export const MAX_SOURCE_LENGTH = 500

// A macro can copy its argument many times over, so a few hundred characters
// could make megabytes of HTML. Built-in macros don't copy their arguments, so
// maxExpand is enough for them. This matches MACRO_DEFINITION in
// Markdown::ExtractMath.
const MACRO_DEFINITION =
  /\\(?:[gex]?def|let|futurelet|global|long|(?:new|renew|provide)command)(?![a-zA-Z@])/

export type MathClasses = Record<
  'mathDisplay' | 'mathInline' | 'mathInvalid' | 'mathError',
  string
>

type Drawing = { html: string } | { error: string }

// KaTeX's settings for text that anyone can write. `trust: false` turns off
// the commands that add links, classes, ids, styles or images. `maxSize` (in
// ems) and `maxExpand` stop an expression from drawing something huge or
// expanding macros without end. Built-in commands such as \neq and \iff are
// macros, and 500 characters of them with letters between need about 400
// expansions. `strict: 'ignore'` draws LaTeX that KaTeX accepts but isn't
// standard, such as Unicode letters in math, without warnings in the console.
const OPTIONS: KatexOptions = {
  throwOnError: true,
  trust: false,
  maxSize: 10,
  maxExpand: 500,
  strict: 'ignore',
  output: 'htmlAndMathml',
}

let katexModule: Promise<Katex> | null = null
let loadedKatex: Katex | null = null

export function loadKatex(): Promise<Katex> {
  katexModule ??= import('./katex').then(
    (module) => {
      loadedKatex = module.default
      return module.default
    },
    (error: unknown) => {
      katexModule = null
      throw error
    }
  )
  return katexModule
}

// The first MAX_EXPRESSIONS expressions inside `root` that aren't drawn yet.
export function findMath(root: ParentNode): HTMLElement[] {
  return Array.from(
    root.querySelectorAll<HTMLElement>(
      'pre[data-math="display"], code[data-math="inline"]'
    )
  )
    .filter((element) => !element.hasAttribute('data-math-error'))
    .slice(0, MAX_EXPRESSIONS)
}

export function renderMath(
  katex: Katex,
  source: string,
  displayMode: boolean
): Drawing {
  if (source.length > MAX_SOURCE_LENGTH) {
    return {
      error: i18n.t('utils/forum/math.ts:tooLong', {
        max: MAX_SOURCE_LENGTH.toLocaleString(pageLocale()),
      }),
    }
  }
  if (MACRO_DEFINITION.test(source)) {
    return { error: i18n.t('utils/forum/math.ts:definesMacro') }
  }
  try {
    return { html: katex.renderToString(source, { ...OPTIONS, displayMode }) }
  } catch (error) {
    return { error: error instanceof Error ? error.message : String(error) }
  }
}

/**
 * Draws each expression inside `root` in its place. Once KaTeX has loaded,
 * this happens at once, so the composer's preview doesn't flash the TeX as the
 * author types. Returns a function that stops a drawing that is waiting for
 * KaTeX to load.
 */
export function drawMath(root: HTMLElement, classes: MathClasses): () => void {
  if (findMath(root).length === 0) {
    return () => undefined
  }
  if (loadedKatex) {
    drawAll(loadedKatex, root, classes)
    return () => undefined
  }

  let cancelled = false
  loadKatex().then(
    (katex) => {
      if (!cancelled) {
        drawAll(katex, root, classes)
      }
    },
    // The TeX stays on the page.
    () => undefined
  )
  return () => {
    cancelled = true
  }
}

function drawAll(katex: Katex, root: HTMLElement, classes: MathClasses) {
  findMath(root).forEach((element) => {
    const display = element.dataset.math === 'display'
    const drawing = renderMath(katex, element.textContent ?? '', display)
    if ('html' in drawing) {
      showMath(element, drawing.html, display, classes)
    } else {
      showError(element, drawing.error, display, classes)
    }
  })
}

function showMath(
  element: HTMLElement,
  html: string,
  display: boolean,
  classes: MathClasses
) {
  const math = document.createElement(display ? 'div' : 'span')
  math.className = display ? classes.mathDisplay : classes.mathInline
  math.innerHTML = html
  element.replaceWith(math)
}

// The TeX stays, marked as invalid, with KaTeX's message after it.
function showError(
  element: HTMLElement,
  error: string,
  display: boolean,
  classes: MathClasses
) {
  element.setAttribute('data-math-error', '')
  element.classList.add(classes.mathInvalid)
  const message = document.createElement(display ? 'p' : 'span')
  message.className = classes.mathError
  message.textContent = display
    ? i18n.t('utils/forum/math.ts:cantDraw', { error })
    : ` (${error})`
  element.after(message)
}
