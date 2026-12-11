/* eslint-disable testing-library/no-node-access -- The time element inside the button has no accessible query. */
import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { PostEditedNote } from '@/components/forum/post/PostEditedNote'
import type { ForumPost } from '@/components/forum/types'

jest.mock('@/components/forum/post/PostRevisionsModal', () => ({
  PostRevisionsModal: () => <p>History</p>,
}))

const post = {
  id: 9,
  number: 6,
  editedAt: '2026-11-01T00:00:00Z',
  revisionsCount: 1,
} as ForumPost

describe('PostEditedNote', () => {
  it('says when the post was edited, with the exact time on hover', () => {
    render(<PostEditedNote post={post} />)

    const button = screen.getByRole('button', { name: /^Edited / })
    const time = button.querySelector('time')
    expect(time).toHaveAttribute('datetime', '2026-11-01T00:00:00Z')
    expect(time).toHaveAttribute('title', 'Sun, 01 Nov 2026 00:00:00 GMT')
  })

  // Anyone who can read the post can read its history, signed out included.
  it('opens the history', () => {
    render(<PostEditedNote post={post} />)

    fireEvent.click(screen.getByRole('button', { name: /^Edited / }))

    expect(screen.getByText('History')).toBeInTheDocument()
  })

  it('shows nothing for a post that has not been edited', () => {
    render(<PostEditedNote post={{ ...post, revisionsCount: 0 }} />)

    expect(screen.queryByRole('button')).not.toBeInTheDocument()
  })
})
