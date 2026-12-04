import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { PostCard } from '@/components/moderation/PostCard'
import type { PostToCheck } from '@/components/moderation/types'

const mockRun = jest.fn()
jest.mock('@/hooks/moderation/use-moderation-action', () => ({
  useModerationAction: () => ({ isRunning: false, run: mockRun }),
}))

const post: PostToCheck = {
  id: 3,
  label: 'Mentoring post',
  context: 'Mentoring post to alice on Ruby: Two Fer',
  postedAt: '2026-12-02T10:00:00Z',
  content: 'Sign up to my course',
  flaggedAt: '2026-12-03T08:56:35Z',
  author: {
    handle: 'bob',
    avatarUrl: 'https://example.com/bob.png',
    links: { profile: '/profiles/bob' },
  },
  reasons: [
    {
      id: 3,
      source: 'report',
      reason: 'Looks like an advert for a paid course',
      flaggedQuestion: null,
      score: null,
      content: 'Sign up to my course',
      context: 'Mentoring post to alice on Ruby: Two Fer',
      record: {
        label: 'Mentoring post',
        url: null,
        postedAt: '2026-12-02T10:00:00Z',
      },
      reporter: {
        handle: 'iHiD',
        numReports: 1,
        numDismissedReports: 0,
        links: { profile: '/profiles/iHiD' },
      },
      createdAt: '2026-12-03T08:56:35Z',
    },
    {
      id: 4,
      source: 'jev',
      reason:
        'Our classifier flagged this: Is this spam or self-promotion? (score 0.93)',
      flaggedQuestion: 'spam',
      score: 0.93,
      content: 'Sign up to my course',
      context: 'Mentoring post to alice on Ruby: Two Fer',
      record: {
        label: 'Mentoring post',
        url: null,
        postedAt: '2026-12-02T10:00:00Z',
      },
      reporter: null,
      createdAt: '2026-12-03T08:56:35Z',
    },
  ],
  links: {
    context: 'https://exercism.org/somewhere',
    approve: '/api/v2/moderation/items/3/approve',
    reject: '/api/v2/moderation/items/3/reject',
    disableAuthor: '/api/v2/moderation/users/bob/disable',
  },
}

beforeEach(() => mockRun.mockClear())

test('shows who wrote the post, what it is, its text and why it was flagged', () => {
  render(<PostCard post={post} />)

  expect(screen.getByRole('link', { name: 'bob' })).toHaveAttribute(
    'href',
    '/profiles/bob'
  )
  expect(screen.getByText(/^Posted 2 Dec 2026, flagged /)).toBeInTheDocument()
  expect(
    screen.getByText('Mentoring post to alice on Ruby: Two Fer')
  ).toBeInTheDocument()
  expect(screen.getByRole('link', { name: 'View in context' })).toHaveAttribute(
    'href',
    'https://exercism.org/somewhere'
  )
  expect(screen.getByText('Sign up to my course')).toBeInTheDocument()
  expect(screen.getByText('Report')).toBeInTheDocument()
  expect(screen.getByRole('link', { name: 'iHiD' })).toHaveAttribute(
    'href',
    '/profiles/iHiD'
  )
  expect(
    screen.getByText(': Looks like an advert for a paid course', {
      exact: false,
    })
  ).toBeInTheDocument()
  expect(screen.getByText('1 report, none dismissed')).toBeInTheDocument()
  expect(screen.getByText('Classifier')).toBeInTheDocument()
  expect(screen.getByText('Spam, 93%')).toBeInTheDocument()
})

test('has no link to the context when the post has none', () => {
  render(
    <PostCard post={{ ...post, links: { ...post.links, context: null } }} />
  )

  expect(
    screen.queryByRole('link', { name: 'View in context' })
  ).not.toBeInTheDocument()
})

test('Approve and Reject send the decision', () => {
  render(<PostCard post={post} />)

  userEvent.click(screen.getByRole('button', { name: 'Approve Post' }))
  userEvent.click(screen.getByRole('button', { name: 'Reject Post' }))

  expect(mockRun).toHaveBeenNthCalledWith(
    1,
    '/api/v2/moderation/items/3/approve'
  )
  expect(mockRun).toHaveBeenNthCalledWith(
    2,
    '/api/v2/moderation/items/3/reject',
    {
      confirm: 'Reject this post?',
    }
  )
})
