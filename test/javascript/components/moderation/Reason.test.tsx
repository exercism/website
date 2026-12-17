import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { Reason } from '@/components/moderation/Reason'
import type { Reporter, ReviewItem } from '@/components/moderation/types'

const buildReporter = (
  numReports: number | null,
  numDismissedReports: number | null
): Reporter => ({
  handle: 'bob',
  numReports,
  numDismissedReports,
  links: { profile: '/profiles/bob' },
})

const buildItem = (overrides: Partial<ReviewItem> = {}): ReviewItem => ({
  id: 1,
  source: 'jev',
  reason: null,
  flaggedQuestion: 'spam',
  score: 0.93,
  content: 'Buy cheap essays',
  context: null,
  record: null,
  reporter: null,
  createdAt: '2026-12-03T08:56:35Z',
  ...overrides,
})

test('a report shows the reporter, their reason and their history', () => {
  render(
    <Reason
      item={buildItem({
        source: 'report',
        reason: 'An advert',
        reporter: buildReporter(3, 1),
      })}
    />
  )

  expect(screen.getByText('Report')).toBeInTheDocument()
  expect(screen.getByRole('link', { name: 'bob' })).toHaveAttribute(
    'href',
    '/profiles/bob'
  )
  expect(screen.getByText('3 reports, 1 dismissed')).toBeInTheDocument()
})

test('the history says none when no report was dismissed', () => {
  render(
    <Reason
      item={buildItem({ source: 'report', reporter: buildReporter(1, 0) })}
    />
  )

  expect(screen.getByText('1 report, none dismissed')).toBeInTheDocument()
})

test('a report has no history when the counts are unknown', () => {
  render(
    <Reason
      item={buildItem({
        source: 'report',
        reporter: buildReporter(null, null),
      })}
    />
  )

  expect(screen.queryByText(/dismissed/)).not.toBeInTheDocument()
})

test('the classifier names the problem and gives the score as a percentage', () => {
  render(<Reason item={buildItem()} />)

  expect(screen.getByText('Classifier')).toBeInTheDocument()
  expect(screen.getByText('Spam, 93%')).toBeInTheDocument()
})

test('the classifier says Flagged when it names no problem', () => {
  render(<Reason item={buildItem({ flaggedQuestion: null, score: null })} />)

  expect(screen.getByText('Flagged')).toBeInTheDocument()
})

test('a system item shows its reason', () => {
  render(
    <Reason item={buildItem({ source: 'system', reason: 'Joined recently' })} />
  )

  expect(screen.getByText('System')).toBeInTheDocument()
  expect(screen.getByText('Joined recently')).toBeInTheDocument()
})

test('a reporter without a public profile is bold text, with no link', () => {
  render(
    <Reason
      item={buildItem({
        source: 'report',
        reason: 'An advert',
        reporter: { ...buildReporter(null, null), links: { profile: null } },
      })}
    />
  )

  expect(screen.getByText('bob').tagName).toBe('STRONG')
  expect(screen.queryByRole('link', { name: 'bob' })).not.toBeInTheDocument()
})
