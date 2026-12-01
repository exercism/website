import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { PostActions } from '@/components/forum/post/PostActions'
import type {
  ForumPost,
  ForumThread,
  ThreadViewerState,
} from '@/components/forum/types'

jest.mock('@inertiajs/react', () => ({
  router: { patch: jest.fn(), delete: jest.fn() },
}))
jest.mock('@/components/forum/composer/EditPostModal', () => ({
  EditPostModal: ({ open }: { open: boolean }) =>
    open ? <p>Editing</p> : null,
}))
jest.mock('@/components/forum/post/LikeButton', () => ({
  LikeButton: () => null,
}))
jest.mock('@/components/forum/thread/ReplyLink', () => ({
  ReplyLink: ({ children }: { children: React.ReactNode }) => (
    <a href="/reply">{children}</a>
  ),
}))

const thread = {
  id: 71,
  slug: 'welcome',
  title: 'Welcome',
  is_closed: false,
} as ForumThread
const post = {
  id: 200,
  number: 5,
  author: { handle: 'alice' },
  is_solution: false,
} as ForumPost
const viewerState: ThreadViewerState = {
  liked_post_ids: [],
  editable_post_ids: [200],
  can_mark_solution: true,
}

describe('PostActions', () => {
  beforeEach(() => jest.clearAllMocks())

  it('marks a post as the solution', () => {
    render(
      <PostActions post={post} thread={thread} viewerState={viewerState} />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Mark as solution' }))

    expect(router.patch).toHaveBeenCalledWith(
      '/forum/threads/71/solution',
      { post_id: 200 },
      expect.objectContaining({
        only: ['thread', 'posts'],
        preserveScroll: true,
      })
    )
  })

  it('unmarks the solution', () => {
    render(
      <PostActions
        post={{ ...post, is_solution: true }}
        thread={thread}
        viewerState={viewerState}
      />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Unmark solution' }))

    expect(router.delete).toHaveBeenCalledWith(
      '/forum/threads/71/solution',
      expect.anything()
    )
  })

  it('opens the editor', () => {
    render(
      <PostActions post={post} thread={thread} viewerState={viewerState} />
    )

    fireEvent.click(screen.getByRole('button', { name: 'Edit' }))

    expect(screen.getByText('Editing')).toBeInTheDocument()
  })

  it("leaves out what a visitor can't do", () => {
    render(<PostActions post={post} thread={thread} viewerState={null} />)

    expect(screen.queryByRole('button')).not.toBeInTheDocument()
    expect(screen.getByRole('link', { name: 'Reply' })).toBeInTheDocument()
  })

  it('has no reply link in a closed thread', () => {
    render(
      <PostActions
        post={post}
        thread={{ ...thread, is_closed: true }}
        viewerState={viewerState}
      />
    )

    expect(screen.queryByRole('link')).not.toBeInTheDocument()
  })
})
