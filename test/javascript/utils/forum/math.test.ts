/* eslint-disable testing-library/no-node-access -- These helpers work on plain HTML. */
// renderMath is imported under another name, as the testing-library lint rules
// treat any render* function as a component render.
import katex from 'katex'
import {
  drawMath,
  findMath,
  loadKatex,
  MAX_EXPRESSIONS,
  MAX_SOURCE_LENGTH,
  renderMath as toDrawing,
  type MathClasses,
} from '@/utils/forum/math'

const classes: MathClasses = {
  mathDisplay: 'display',
  mathInline: 'inline',
  mathInvalid: 'invalid',
  mathError: 'error',
}

function build(html: string): HTMLElement {
  document.body.innerHTML = `<div>${html}</div>`
  return document.body.firstElementChild as HTMLElement
}

async function draw(html: string): Promise<HTMLElement> {
  const root = build(html)
  await loadKatex()
  drawMath(root, classes)
  return root
}

describe('drawMath', () => {
  it('draws display math in a block, and inline math in a span', async () => {
    const root = await draw(
      '<pre data-math="display">\\frac{a}{b}</pre><p>So <code data-math="inline">x^2</code> grows.</p>'
    )

    const display = root.querySelector('div.display')
    expect(display?.querySelector('.katex-display')).not.toBeNull()
    expect(root.querySelector('p > span.inline .katex')).not.toBeNull()
    expect(root.querySelector('[data-math]')).toBeNull()
    expect(root.querySelector('p')?.textContent).toContain('So ')
  })

  it('keeps the TeX for screen readers, in KaTeX’s MathML', async () => {
    const root = await draw('<code data-math="inline">x^2</code>')

    expect(
      root.querySelector('annotation[encoding="application/x-tex"]')
        ?.textContent
    ).toBe('x^2')
  })

  it('shows the source with the error for invalid math', async () => {
    const root = await draw(
      '<pre data-math="display">\\frac{a</pre><p><code data-math="inline">\\nope</code></p>'
    )

    const pre = root.querySelector('pre')
    expect(pre?.textContent).toBe('\\frac{a')
    expect(pre?.classList).toContain('invalid')
    expect(pre?.nextElementSibling?.textContent).toMatch(
      /^This math can’t be drawn: KaTeX parse error/
    )
    const code = root.querySelector('code')
    expect(code?.textContent).toBe('\\nope')
    expect(code?.nextElementSibling?.textContent).toMatch(
      /Undefined control sequence/
    )
  })

  it('draws each error only once', async () => {
    const root = await draw('<pre data-math="display">\\frac{a</pre>')
    drawMath(root, classes)

    expect(root.querySelectorAll('.error')).toHaveLength(1)
  })

  it('waits for KaTeX to load, and draws nothing once cancelled', async () => {
    let fresh!: typeof import('@/utils/forum/math')
    jest.isolateModules(() => {
      fresh = require('@/utils/forum/math')
    })
    const root = build(
      '<code data-math="inline">y</code><pre data-math="display">z</pre>'
    )
    const other = document.createElement('div')
    other.innerHTML = '<code data-math="inline">w</code>'

    const cancel = fresh.drawMath(root, classes)
    fresh.drawMath(other, classes)
    cancel()
    expect(other.querySelector('.inline')).toBeNull()
    await fresh.loadKatex()

    expect(root.querySelector('.katex')).toBeNull()
    expect(other.querySelector('.inline .katex')).not.toBeNull()
  })

  it('ignores elements a post marked as math in other ways', async () => {
    const root = await draw(
      '<div data-math="display">x</div><span data-math="inline">y</span>'
    )

    expect(root.querySelector('.katex')).toBeNull()
  })
})

describe('findMath', () => {
  it('finds at most MAX_EXPRESSIONS', () => {
    const root = build(
      '<code data-math="inline">x</code>'.repeat(MAX_EXPRESSIONS + 5)
    )

    expect(findMath(root)).toHaveLength(MAX_EXPRESSIONS)
  })
})

describe('renderMath', () => {
  it('refuses untrusted commands', () => {
    const link = toDrawing(katex, '\\href{javascript:alert(1)}{x}', false)
    expect(link).toEqual({ html: expect.not.stringMatching(/<a\s/) })

    const classed = toDrawing(katex, '\\htmlClass{x}{y}', false)
    expect(classed).toEqual({ html: expect.not.stringMatching(/class="x/) })
  })

  it('limits sizes and macro expansion', () => {
    const big = toDrawing(katex, '\\rule{1000em}{1000em}', true)
    expect(big).toEqual({
      html: expect.stringContaining('border-right-width:10em'),
    })

    const many = toDrawing(katex, '\\iff'.repeat(100), true)
    expect(many).toEqual({
      error: expect.stringMatching(/Too many expansions/),
    })
  })

  it('refuses math that defines macros', () => {
    for (const source of [
      '\\def\\a{x}\\a',
      '\\gdef\\a#1{#1#1}\\a{x}',
      '\\newcommand{\\a}{x}\\a',
      '\\let\\a=\\sqrt\\a{x}',
    ]) {
      expect(toDrawing(katex, source, true)).toEqual({
        error: 'Math can’t define macros.',
      })
    }
    expect(
      toDrawing(katex, '\\left( \\leq \\longrightarrow \\deg \\right)', true)
    ).toEqual({
      html: expect.any(String),
    })
  })

  // 70 nested roots draw about 75KB of HTML.
  it('draws the longest allowed math in a modest amount of HTML', () => {
    const nested = '\\sqrt{'.repeat(70) + 'x' + '}'.repeat(70)
    expect(nested.length).toBeLessThanOrEqual(MAX_SOURCE_LENGTH)

    const drawing = toDrawing(katex, nested, true)
    expect(drawing).toEqual({ html: expect.any(String) })
    expect((drawing as { html: string }).html.length).toBeLessThan(200_000)
  })

  it('refuses very long math', () => {
    expect(toDrawing(katex, 'x'.repeat(MAX_SOURCE_LENGTH + 1), true)).toEqual({
      error: 'Math can be up to 500 characters long.',
    })
  })
})
