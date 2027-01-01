import { unlinkedMentionAt } from '@/utils/forum/mentions'

// Forum::Post::RenderMentionsTest covers how the server renders mentions.
function contentWith(html: string): HTMLElement {
  const root = document.createElement('div')
  root.innerHTML = html
  return root
}

describe('unlinkedMentionAt', () => {
  test('finds the unlinked mention and its handle', () => {
    const root = contentWith(
      '<p>Thanks <strong class="mention">@ErikSchierboom</strong></p>'
    )
    const mention = root.querySelector('strong')

    expect(unlinkedMentionAt(mention)).toEqual({
      element: mention,
      handle: 'ErikSchierboom',
    })
  })

  test('skips linked mentions and other bold text', () => {
    const root = contentWith(
      '<p><a href="/profiles/bob" class="mention">@bob</a> <strong>bold</strong></p>'
    )

    expect(unlinkedMentionAt(root.querySelector('a'))).toBeNull()
    expect(unlinkedMentionAt(root.querySelector('strong'))).toBeNull()
    expect(unlinkedMentionAt(null)).toBeNull()
  })
})
