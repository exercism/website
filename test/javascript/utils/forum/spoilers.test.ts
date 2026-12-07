// Imported under another name, as the testing-library lint rules treat any
// render* function as a component render.
import { renderPreview as toHtml } from '@/utils/forum/render-preview'
import {
  handleSpoilerClick,
  handleSpoilerKey,
  labelSpoilers,
} from '@/utils/forum/spoilers'

// The same cases as Forum::Post::RenderSpoilersTest, so the preview matches
// the saved post.
const ATTRIBUTES = 'class="spoiler" role="button" tabindex="0"'
const LABELLED =
  'class="spoiler" role="button" aria-label="Reveal spoiler" tabindex="0"'

function render(markdown: string) {
  return toHtml(markdown).trim().replace(/>\s+</g, '><')
}

describe('spoilers in the preview', () => {
  it('renders an inline spoiler', () => {
    expect(render('The answer is [spoiler]42[/spoiler].')).toBe(
      `<p>The answer is <span ${ATTRIBUTES}>42</span>.</p>`
    )
  })

  it('keeps the formatting inside an inline spoiler', () => {
    expect(render('[spoiler]use `map` and **then**[/spoiler]')).toBe(
      `<p><span ${ATTRIBUTES}>use <code>map</code> and <strong>then</strong></span></p>`
    )
  })

  it('ignores the case of the markers', () => {
    expect(render('[SPOILER]x[/Spoiler]')).toBe(
      `<p><span ${ATTRIBUTES}>x</span></p>`
    )
  })

  it('renders a block spoiler around a code block', () => {
    expect(render('[spoiler]\n```ruby\nputs 42\n```\n[/spoiler]')).toBe(
      `<div ${ATTRIBUTES}><pre><code class="language-ruby">puts 42\n</code></pre></div>`
    )
  })

  it('keeps the text around a block spoiler', () => {
    expect(render('Before\n[spoiler]\nOne\n\nTwo\n[/spoiler]\nAfter')).toBe(
      `<p>Before</p><div ${ATTRIBUTES}><p>One</p><p>Two</p></div><p>After</p>`
    )
  })

  it('renders a spoiler inside a spoiler', () => {
    expect(
      render('[spoiler]\nOuter [spoiler]inner[/spoiler]\n\nMore\n[/spoiler]')
    ).toBe(
      `<div ${ATTRIBUTES}><p>Outer <span ${ATTRIBUTES}>inner</span></p><p>More</p></div>`
    )
  })

  it('renders a spoiler in a quote', () => {
    expect(render('> [spoiler]x[/spoiler]')).toBe(
      `<blockquote><p><span ${ATTRIBUTES}>x</span></p></blockquote>`
    )
  })

  it('leaves markers in code as written', () => {
    expect(render('`[spoiler]x[/spoiler]`')).toBe(
      '<p><code>[spoiler]x[/spoiler]</code></p>'
    )
    expect(render('```\n[spoiler]x[/spoiler]\n```')).toContain(
      '[spoiler]x[/spoiler]'
    )
  })

  it('leaves a marker without a partner as text', () => {
    expect(render('[spoiler] alone')).toBe('<p>[spoiler] alone</p>')
    expect(render('a [/spoiler] b')).toBe('<p>a [/spoiler] b</p>')
    expect(render('[spoiler] [spoiler] x [/spoiler]')).toBe(
      `<p>[spoiler] <span ${ATTRIBUTES}> x </span></p>`
    )
  })

  it("doesn't let an author make a spoiler with HTML", () => {
    expect(render('<span class="spoiler" role="button">x</span>')).toBe(
      '<p><span>x</span></p>'
    )
  })
})

describe('labelling spoilers', () => {
  it("names each hidden spoiler in the reader's language", () => {
    expect(
      labelSpoilers(
        `<p><span ${ATTRIBUTES}>42</span></p><div ${ATTRIBUTES}><p>x</p></div>`
      )
    ).toBe(`<p><span ${LABELLED}>42</span></p><div ${LABELLED}><p>x</p></div>`)
  })
})

describe('revealing a spoiler', () => {
  function spoiler() {
    const element = document.createElement('div')
    element.innerHTML = labelSpoilers(
      `<span ${ATTRIBUTES}><a href="/x">secret</a></span>`
    )
    return element.firstElementChild as HTMLElement
  }

  it('reveals a hidden spoiler that is clicked, even on a link inside it', () => {
    const element = spoiler()
    expect(handleSpoilerClick(element.querySelector('a'))).toBe(true)
    expect(element.getAttribute('role')).toBeNull()
    expect(element.getAttribute('tabindex')).toBeNull()
    expect(element.getAttribute('aria-label')).toBeNull()
  })

  it('lets clicks through once it is revealed', () => {
    const element = spoiler()
    handleSpoilerClick(element)
    expect(handleSpoilerClick(element.querySelector('a'))).toBe(false)
  })

  it('reveals a focused spoiler with Enter or Space', () => {
    const element = spoiler()
    const preventDefault = jest.fn()
    handleSpoilerKey({ key: 'a', target: element, preventDefault })
    expect(element.getAttribute('role')).toBe('button')
    handleSpoilerKey({ key: ' ', target: element, preventDefault })
    expect(element.getAttribute('role')).toBeNull()
    expect(preventDefault).toHaveBeenCalledTimes(1)
  })
})
