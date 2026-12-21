import { renderMarkdown as toHtml } from '@/components/editor/AssistantChat/markdown'

describe('renderMarkdown', () => {
  it('marks inline math for KaTeX', () => {
    expect(toHtml('So $10^{\\text{value}}$ is big.')).toBe(
      '<p>So <code data-math="inline">10^{\\text{value}}</code> is big.</p>\n'
    )
  })

  it('marks math at the start and end of a line', () => {
    expect(toHtml('$x^2$ grows faster than $x$.')).toBe(
      '<p><code data-math="inline">x^2</code> grows faster than <code data-math="inline">x</code>.</p>\n'
    )
  })

  it('marks display math on its own lines', () => {
    expect(toHtml('The sum is:\n$$\n\\sum_{i=1}^{n} i\n$$\nso it grows.')).toBe(
      '<p>The sum is:</p>\n<pre data-math="display">\\sum_{i=1}^{n} i</pre>\n<p>so it grows.</p>\n'
    )
  })

  it('marks display math on one line', () => {
    expect(toHtml('$$\\frac{a}{b}$$')).toBe(
      '<pre data-math="display">\\frac{a}{b}</pre>\n'
    )
  })

  it('escapes the TeX', () => {
    expect(toHtml('$a<b$')).toBe(
      '<p><code data-math="inline">a&lt;b</code></p>\n'
    )
  })

  it.each([
    'It costs $5 and $10.',
    'It costs $5-$10.',
    'Use $HOME/$USER here.',
    'Between $ 5 and $ 6.',
    'Escaped \\$x\\$ stays.',
  ])('leaves dollar signs in %p as text', (markdown) => {
    expect(toHtml(markdown)).not.toContain('data-math')
  })

  it('leaves dollar signs in code as code', () => {
    const html = toHtml('Run `echo $x$` or:\n\n```sh\necho $HOME $x$\n$$\n```')

    expect(html).not.toContain('data-math')
    expect(html).toContain('<code>echo $x$</code>')
    expect(html).toContain('echo $HOME $x$\n$$')
  })
})
