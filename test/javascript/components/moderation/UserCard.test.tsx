import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { UserCard } from '@/components/moderation/UserCard'
import type { ReviewItem, UserToCheck } from '@/components/moderation/types'

const mockRun = jest.fn()
jest.mock('@/hooks/moderation/use-moderation-action', () => ({
  useModerationAction: () => ({ isRunning: false, run: mockRun }),
}))

const jevItem: ReviewItem = {
  id: 1,
  source: 'jev',
  reason: 'Our classifier flagged this as spam (score 0.93)',
  flaggedQuestion: 'spam',
  score: 0.93,
  content: 'Buy cheap essays',
  context: 'Mentoring post to alice on Ruby: Two Fer',
  record: {
    label: 'Mentoring post',
    url: null,
    postedAt: '2026-12-02T10:00:00Z',
  },
  reporter: null,
  createdAt: '2026-12-03T08:56:35Z',
}

const bob: UserToCheck = {
  handle: 'bob',
  name: 'Bob',
  avatarUrl: 'https://example.com/bob.png',
  isInPurgatory: true,
  since: '2026-12-03T08:56:35Z',
  joinedAt: '2023-08-21T16:49:51Z',
  trustLevel: 'untrusted',
  reputation: 1200,
  contentCounts: [
    { label: 'Mentoring post', count: 2 },
    { label: 'Solution comment', count: 1 },
    { label: 'Mentoring request', count: 0 },
  ],
  reasons: [jevItem],
  actions: [
    {
      id: 1,
      description: 'Put in purgatory',
      actorHandle: 'exercism-bot',
      userHandle: 'bob',
      reason: null,
      createdAt: '2026-12-03T08:56:35Z',
    },
  ],
  recentContent: [
    {
      label: 'Solution comment',
      text: 'Nice solution',
      createdAt: '2026-12-01T10:00:00Z',
      url: 'https://exercism.org/somewhere',
    },
  ],
  links: {
    profile: '/profiles/bob',
    approve: '/api/v2/moderation/users/bob/approve',
    disable: '/api/v2/moderation/users/bob/disable',
    dismiss: null,
  },
}

const flagged: UserToCheck = {
  ...bob,
  handle: 'gh-onboard-test',
  isInPurgatory: false,
  trustLevel: 'maturing',
  reasons: [
    {
      ...jevItem,
      id: 2,
      record: null,
      context: "First reply to alice's mentoring request on Ruby: Two Fer",
    },
  ],
  links: {
    profile: '/profiles/gh-onboard-test',
    approve: '/api/v2/moderation/users/gh-onboard-test/approve',
    disable: '/api/v2/moderation/users/gh-onboard-test/disable',
    dismiss: '/api/v2/moderation/items/2/dismiss',
  },
}

beforeEach(() => {
  mockRun.mockClear()
})

test('a user without a public profile is bold text, with no link', () => {
  render(<UserCard user={{ ...bob, links: { ...bob.links, profile: null } }} />)

  expect(screen.getByText('bob').tagName).toBe('STRONG')
  expect(screen.queryByRole('link', { name: 'bob' })).not.toBeInTheDocument()
})

test('describes a user in purgatory and why they are there', () => {
  render(<UserCard user={bob} />)

  expect(screen.getByRole('link', { name: 'bob' })).toHaveAttribute(
    'href',
    '/profiles/bob'
  )
  expect(screen.getByText('Bob')).toBeInTheDocument()
  expect(screen.getByText(/^In purgatory,/)).toHaveTextContent(
    /^In purgatory, \S/
  )
  expect(screen.getByText('Aug 2023')).toBeInTheDocument()
  expect(screen.getByText('Untrusted')).toBeInTheDocument()
  expect(screen.getByText('1,200')).toBeInTheDocument()
  expect(screen.getByText('3')).toBeInTheDocument()
  expect(screen.getByText('Spam, 93%')).toBeInTheDocument()
  expect(screen.getByText('What triggered the review')).toBeInTheDocument()
  expect(
    screen.getByText('Mentoring post to alice on Ruby: Two Fer')
  ).toBeInTheDocument()
  expect(screen.getByText('Posted')).toHaveTextContent(/^Posted 2 Dec 2026$/)
  expect(screen.getByText('Buy cheap essays')).toBeInTheDocument()
  expect(screen.getByText('1 other recent post')).toBeInTheDocument()
  expect(screen.getByText('Nice solution')).toBeInTheDocument()
  expect(
    screen.getByText(': Put in purgatory by exercism-bot')
  ).toHaveTextContent(/^3 Dec 2026: Put in purgatory by exercism-bot$/)
  expect(
    screen.queryByRole('button', { name: 'Dismiss Flag' })
  ).not.toBeInTheDocument()
})

test('describes a flagged user, who can be dismissed', () => {
  render(<UserCard user={flagged} />)

  expect(screen.getByText(/^Flagged,/)).toHaveTextContent(/^Flagged, \S/)
  expect(
    screen.getByText(
      "First reply to alice's mentoring request on Ruby: Two Fer"
    )
  ).toBeInTheDocument()
  expect(
    screen.getByText('Blocked from sending by our classifier.')
  ).toBeInTheDocument()
  expect(
    screen.getByRole('button', { name: 'Dismiss Flag' })
  ).toBeInTheDocument()
})

test('describes a report with the reporter and their history', () => {
  const reported = {
    ...jevItem,
    source: 'report' as const,
    reason: 'Rude',
    score: null,
    flaggedQuestion: null,
    record: {
      label: 'Solution comment',
      url: '/somewhere',
      postedAt: '2026-12-02T10:00:00Z',
    },
    reporter: {
      handle: 'alice',
      numReports: 2,
      numDismissedReports: 1,
      links: { profile: '/profiles/alice' },
    },
  }
  render(<UserCard user={{ ...bob, reasons: [reported], recentContent: [] }} />)

  expect(screen.getByText('Report')).toBeInTheDocument()
  expect(screen.getByRole('link', { name: 'alice' })).toHaveAttribute(
    'href',
    '/profiles/alice'
  )
  expect(screen.getByText(': Rude', { exact: false })).toBeInTheDocument()
  expect(screen.getByText('2 reports, 1 dismissed')).toBeInTheDocument()
  expect(screen.getByRole('link', { name: 'View in context' })).toHaveAttribute(
    'href',
    '/somewhere'
  )
})

test('Dismiss Flag sends the decision straight away', () => {
  render(<UserCard user={flagged} />)

  userEvent.click(screen.getByRole('button', { name: 'Dismiss Flag' }))

  expect(mockRun).toHaveBeenCalledWith('/api/v2/moderation/items/2/dismiss')
})

test('Approve and Disable ask first in a dialog', () => {
  render(<UserCard user={flagged} />)

  userEvent.click(
    screen.getByRole('button', { name: 'Permanently approve user' })
  )
  expect(mockRun).not.toHaveBeenCalled()
  expect(screen.getByText('Approve this user?')).toBeInTheDocument()
  userEvent.click(
    screen.getAllByRole('button', { name: 'Permanently approve user' })[1]
  )
  expect(mockRun).toHaveBeenLastCalledWith(
    '/api/v2/moderation/users/gh-onboard-test/approve'
  )

  userEvent.click(screen.getByRole('button', { name: 'Disable user' }))
  expect(screen.getByText('Disable this user?')).toBeInTheDocument()
  userEvent.click(screen.getAllByRole('button', { name: 'Disable user' })[1])
  expect(mockRun).toHaveBeenLastCalledWith(
    '/api/v2/moderation/users/gh-onboard-test/disable'
  )
})

test('cancelling the dialog does nothing', () => {
  render(<UserCard user={flagged} />)

  userEvent.click(screen.getByRole('button', { name: 'Disable user' }))
  userEvent.click(screen.getByRole('button', { name: 'Cancel' }))

  expect(mockRun).not.toHaveBeenCalled()
})
