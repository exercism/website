import React from 'react'
import { act, render, screen } from '@testing-library/react'
import { QuoteSelection } from '@/components/forum/thread/QuoteSelection'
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

describe('QuoteSelection', () => {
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
})
