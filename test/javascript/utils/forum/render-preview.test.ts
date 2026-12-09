// Imported under another name, as the testing-library lint rules treat any
// render* function as a component render.
import { renderPreview as toHtml } from '@/utils/forum/render-preview'

describe('renderPreview', () => {
  it('renders markdown with headings one level down, as the server does', () => {
    expect(toHtml('# Title\n\nSome **bold**')).toBe(
      '<h2>Title</h2>\n<p>Some <strong>bold</strong></p>\n'
    )
  })

  it('has no hard line breaks, like the server', () => {
    expect(toHtml('one\ntwo')).toBe('<p>one\ntwo</p>\n')
  })

  it('keeps a code block’s language class', () => {
    expect(toHtml('```ruby\nputs 1\n```')).toContain(
      '<code class="language-ruby">'
    )
  })

  it('removes scripts, event handlers and javascript: links', () => {
    const html = toHtml(
      '<script>alert(1)</script>\n\n<a href="javascript:alert(1)" onclick="x()">hi</a> [link](javascript:alert(2))'
    )
    expect(html).not.toMatch(/script|onclick|javascript:/)
    expect(html).toContain('hi')
  })

  it('keeps details and a valid time, and drops other classes', () => {
    const html = toHtml(
      '<details><summary>More</summary>\n\nHidden\n\n</details>\n\n<time datetime="2026-12-02T10:00:00Z" class="x">then</time>'
    )
    expect(html).toContain('<details><summary>More</summary>')
    expect(html).toContain('<time datetime="2026-12-02T10:00:00Z">then</time>')
  })

  it('links an image from another site instead of loading it', () => {
    expect(toHtml('![a cat](https://elsewhere.test/cat.png)')).toBe(
      '<p><a href="https://elsewhere.test/cat.png" rel="nofollow">a cat</a></p>\n'
    )
  })

  it('shows an image from this site', () => {
    expect(toHtml('![me](/uploads/me.png)')).toBe(
      '<p><img src="/uploads/me.png" alt="me"></p>\n'
    )
  })

  describe('math', () => {
    it('marks inline math, leaving its TeX alone', () => {
      expect(toHtml('Area is [math]\\pi r_1 * r_2[/math] here.')).toBe(
        '<p>Area is <code data-math="inline">\\pi r_1 * r_2</code> here.</p>\n'
      )
    })

    it('makes math that is a paragraph on its own display math', () => {
      expect(toHtml('[math]\na \\\\ b < c\n[/MATH]')).toBe(
        '<pre data-math="display">a \\\\ b &lt; c</pre>\n'
      )
    })

    it('leaves math in code, empty math and escaped math as text', () => {
      const html = toHtml(
        '`[math]x[/math]` [math] [/math] \\[math]y[/math]\n\n```\n[math]z[/math]\n```'
      )
      expect(html).not.toContain('data-math')
      expect(html).toContain('<code>[math]x[/math]</code>')
    })

    it('finds no math across a blank line', () => {
      expect(toHtml('[math]a\n\nb[/math]')).not.toContain('data-math')
    })

    it('removes data-math that a post writes itself', () => {
      const html = toHtml(
        '<pre data-math="display">x</pre> <code data-math="inline" data-math-key="">y</code>'
      )
      expect(html).not.toContain('data-math')
    })
  })
})
