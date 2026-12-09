import React from 'react'
import { act, fireEvent, render, screen } from '@testing-library/react'
import { MovePostsBar } from '@/components/forum/thread/MovePostsBar'
import type { ForumPost, ForumThread } from '@/components/forum/types'
import { usePostSelection } from '@/hooks/forum/use-post-selection'

jest.mock('@/components/forum/thread/MovePostsModal', () => ({
  MovePostsModal: ({ posts }: { posts: ForumPost[] }) => (
    <p>Moving {posts.map((post) => post.number).join(', ')}</p>
  ),
}))

const thread = { id: 7, title: 'Second languages' } as ForumThread
const posts = [1, 2, 3].map((number) => ({ id: number * 10, number }))

describe('MovePostsBar', () => {
  afterEach(() => act(() => usePostSelection.getState().stop()))

  it('shows nothing until a moderator starts choosing', () => {
    render(
      <MovePostsBar
        thread={thread}
        posts={posts as ForumPost[]}
        categories={[]}
      />
    )

    expect(screen.queryByRole('region')).toBeNull()
  })

  it('counts the chosen posts, and moves them', () => {
    render(
      <MovePostsBar
        thread={thread}
        posts={posts as ForumPost[]}
        categories={[]}
      />
    )
    act(() => usePostSelection.getState().start(7))
    const move = screen.getByRole('button', { name: 'Move…' })
    expect(move).toBeDisabled()

    act(() => {
      usePostSelection.getState().toggle(30)
      usePostSelection.getState().toggle(20)
    })
    expect(screen.getByRole('status')).toHaveTextContent('2 posts chosen')
    fireEvent.click(move)

    expect(screen.getByText('Moving 2, 3')).toBeInTheDocument()
  })

  it('stops with Cancel or Escape', () => {
    render(
      <MovePostsBar
        thread={thread}
        posts={posts as ForumPost[]}
        categories={[]}
      />
    )
    act(() => usePostSelection.getState().start(7))

    fireEvent.keyDown(document, { key: 'Escape' })

    expect(usePostSelection.getState().threadId).toBeNull()
    expect(screen.queryByRole('region')).toBeNull()
  })
})
