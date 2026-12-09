import React from 'react'
import { render, screen } from '@testing-library/react'
import { ThreadNumbers } from '@/components/forum/thread/ThreadNumbers'
import type { ForumThread } from '@/components/forum/types'

describe('ThreadNumbers', () => {
  it("shows the thread's numbers, with how many people are watching", () => {
    const thread = {
      postsCount: 12,
      viewsCount: 340,
      likesCount: 1,
      watchersCount: 5,
    } as ForumThread
    render(<ThreadNumbers thread={thread} />)

    expect(screen.getByText('watching')).toBeInTheDocument()
    expect(screen.getByText('5')).toBeInTheDocument()
    expect(screen.getByText('like')).toBeInTheDocument()
  })
})
