import React from 'react'
import { act, render, screen } from '@testing-library/react'
import { QuoteSelection } from '@/components/forum/thread/QuoteSelection'
import { openReplyDock } from '@/hooks/forum/use-reply-dock'
import type { ForumThreadRef } from '@/components/forum/types'

jest.mock('@/hooks/forum/use-viewer', () => ({
  useViewer: () => ({ handle: 'iHiD', isOnboarded: true }),
}))
jest.mock('@/hooks/forum/use-reply-dock', () => ({ openReplyDock: jest.fn() }))

const thread = { id: 71, slug: 'welcome', title: 'Welcome' } as ForumThreadRef

function selectTextOfPost({ moderated }: { moderated: boolean }) {
  document.body.insertAdjacentHTML(
    'beforeend',
    `<article data-post-number="5" data-post-id="200" data-post-handle="alice"
      ${moderated ? 'data-post-moderated="true"' : ''}>
      <div class="c-textual-content"><p>Some words</p></div>
    </article>`
  )
  const range = document.createRange()
  range.selectNodeContents(screen.getByText('Some words'))
  range.getBoundingClientRect = () =>
    ({ top: 100, left: 0, width: 50 } as DOMRect)
  const selection = window.getSelection()!
  selection.removeAllRanges()
  selection.addRange(range)
  act(() => {
    document.dispatchEvent(new Event('selectionchange'))
  })
}

// Chrome and Safari select a whole paragraph on a triple-click by ending the
// range at the start of the next block. After a post's last paragraph, that
// is the post's footer, outside the post's text.
function tripleClickLastParagraph(endOfRange: () => Node) {
  document.body.insertAdjacentHTML(
    'beforeend',
    `<article data-post-number="5" data-post-id="200" data-post-handle="alice">
      <div class="c-textual-content"><p>First line</p><p>Some words</p></div>
      <footer><button>Reply</button></footer>
    </article>
    <article data-post-number="6" data-post-id="201" data-post-handle="bob">
      <div class="c-textual-content"><p>Next post</p></div>
    </article>`
  )
  const range = document.createRange()
  range.setStart(screen.getByText('Some words').firstChild!, 0)
  range.setEnd(endOfRange(), 0)
  const selection = window.getSelection()!
  selection.removeAllRanges()
  selection.addRange(range)
  act(() => {
    document.dispatchEvent(new Event('selectionchange'))
  })
}

describe('QuoteSelection', () => {
  beforeAll(() => {
    Range.prototype.getBoundingClientRect = () =>
      ({ top: 100, left: 0, width: 50 } as DOMRect)
  })

  afterEach(() => {
    window.getSelection()?.removeAllRanges()
    document.body.innerHTML = ''
  })

  it('offers to quote text selected in a post', () => {
    render(<QuoteSelection thread={thread} canReply />)

    selectTextOfPost({ moderated: false })

    expect(screen.getByRole('toolbar')).toBeInTheDocument()
  })

  it('has no Quote for a viewer who cannot reply', () => {
    render(<QuoteSelection thread={thread} canReply={false} />)

    selectTextOfPost({ moderated: false })

    expect(screen.queryByRole('button', { name: 'Quote' })).toBeNull()
    expect(
      screen.getByRole('button', { name: 'Copy Quote' })
    ).toBeInTheDocument()
  })

  it('ignores text selected in a post that others do not see as normal', () => {
    render(<QuoteSelection thread={thread} canReply />)

    selectTextOfPost({ moderated: true })

    expect(screen.queryByRole('toolbar')).not.toBeInTheDocument()
  })

  it('offers to quote a paragraph selected by a triple-click', () => {
    render(<QuoteSelection thread={thread} canReply />)

    tripleClickLastParagraph(() => screen.getByRole('contentinfo'))

    expect(screen.getByRole('toolbar')).toBeInTheDocument()
  })

  it('quotes only the paragraph selected by a triple-click', () => {
    render(<QuoteSelection thread={thread} canReply />)

    tripleClickLastParagraph(() => screen.getByText('Reply').firstChild!)
    act(() => {
      screen.getByRole('button', { name: 'Quote' }).click()
    })

    expect(openReplyDock).toHaveBeenCalledWith(
      expect.anything(),
      expect.objectContaining({ markdown: '@alice wrote:\n> Some words\n\n' })
    )
  })

  it('ignores a selection that takes in text from the next post', () => {
    render(<QuoteSelection thread={thread} canReply />)

    document.body.insertAdjacentHTML(
      'beforeend',
      `<article data-post-number="5" data-post-id="200" data-post-handle="alice">
        <div class="c-textual-content"><p>Some words</p></div>
      </article>
      <article data-post-number="6" data-post-id="201" data-post-handle="bob">
        <div class="c-textual-content"><p>Next post</p></div>
      </article>`
    )
    const range = document.createRange()
    range.setStart(screen.getByText('Some words').firstChild!, 0)
    range.setEnd(screen.getByText('Next post').firstChild!, 4)
    window.getSelection()!.addRange(range)
    act(() => {
      document.dispatchEvent(new Event('selectionchange'))
    })

    expect(screen.queryByRole('toolbar')).not.toBeInTheDocument()
  })
})
