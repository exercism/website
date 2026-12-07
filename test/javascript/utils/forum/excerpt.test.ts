import { excerptFromHtml } from '@/utils/forum/excerpt'

describe('excerptFromHtml', () => {
  it('gives the text of the HTML', () => {
    expect(
      excerptFromHtml(
        '<p>Use <strong>a</strong>b &amp;lt; c</p>\n<p>Then go.</p>'
      )
    ).toBe('Use ab &lt; c Then go.')
  })

  it('leaves out the passages a post quotes', () => {
    expect(
      excerptFromHtml(
        '<p><strong class="mention">@maria</strong> wrote:</p><blockquote><p>Help</p></blockquote><p>Sure.</p>'
      )
    ).toBe('Sure.')
  })

  it('cuts long text between words', () => {
    expect(excerptFromHtml('<p>one two three four</p>', 12)).toBe('one two…')
  })
})
