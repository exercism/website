import { addSpoilerSummaries } from '@/utils/forum/spoilers'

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
