import {
  addSpoilerSummaries,
  handleSpoilerClick,
  handleSpoilerKey,
  labelSpoilers,
} from '@/utils/forum/spoilers'

// Markdown::RenderSpoilersTest covers how the server makes these.
const ATTRIBUTES = 'class="spoiler" role="button" tabindex="0"'
const LABEL = 'class="spoiler" role="button" aria-label="Reveal spoiler"'

describe('addSpoilerSummaries', () => {
  test('gives a spoiler with no summary one', () => {
    expect(addSpoilerSummaries('<details>\n<p>Hidden</p>\n</details>')).toBe(
      '<details><summary>Spoiler</summary>\n<p>Hidden</p>\n</details>'
    )
  })

  test('keeps a spoiler that has a summary', () => {
    const html = '<details>\n<summary>A hint</summary><p>Hidden</p></details>'
    expect(addSpoilerSummaries(html)).toBe(html)
  })
})

describe('labelSpoilers', () => {
  test("names each hidden spoiler in the reader's language", () => {
    expect(
      labelSpoilers(
        `<p><span ${ATTRIBUTES}>42</span></p><div ${ATTRIBUTES}><p>x</p></div>`
      )
    ).toBe(
      `<p><span ${LABEL} tabindex="0">42</span></p>` +
        `<div ${LABEL} tabindex="0"><p>x</p></div>`
    )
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

  test('reveals a hidden spoiler that is clicked, even on a link inside it', () => {
    const element = spoiler()
    expect(handleSpoilerClick(element.querySelector('a'))).toBe(true)
    expect(element.getAttribute('role')).toBeNull()
    expect(element.getAttribute('tabindex')).toBeNull()
    expect(element.getAttribute('aria-label')).toBeNull()
  })

  test('lets clicks through once it is revealed', () => {
    const element = spoiler()
    handleSpoilerClick(element)
    expect(handleSpoilerClick(element.querySelector('a'))).toBe(false)
  })

  test('reveals a focused spoiler with Enter or Space', () => {
    const element = spoiler()
    const preventDefault = jest.fn()
    handleSpoilerKey({ key: 'a', target: element, preventDefault })
    expect(element.getAttribute('role')).toBe('button')
    handleSpoilerKey({ key: ' ', target: element, preventDefault })
    expect(element.getAttribute('role')).toBeNull()
    expect(preventDefault).toHaveBeenCalledTimes(1)
  })
})
