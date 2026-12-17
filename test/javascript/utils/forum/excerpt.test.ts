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
        '<p>maria wrote:</p><blockquote><p>Help</p></blockquote><p>Sure.</p>'
      )
    ).toBe('Sure.')
  })

  it('leaves out older quotes that start with an @mention', () => {
    expect(
      excerptFromHtml(
        '<p><strong class="mention">@maria</strong> wrote:</p><blockquote><p>Help</p></blockquote><p>Sure.</p>'
      )
    ).toBe('Sure.')
  })

  it('leaves out spoilers, and spoilers inside them', () => {
    expect(
      excerptFromHtml(
        '<p>It is <span class="spoiler" role="button">42 <span class="spoiler">x</span> y</span>.</p>' +
          '<div class="spoiler"><p>Secret</p><div class="spoiler"><p>More</p></div><p>Still</p></div><p>Done.</p>'
      )
    ).toBe('It is . Done.')
  })

  it('cuts long text between words', () => {
    expect(excerptFromHtml('<p>one two three four</p>', 12)).toBe('one two…')
  })
})
