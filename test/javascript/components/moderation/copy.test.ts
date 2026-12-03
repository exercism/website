import {
  flaggedTextLabel,
  formatDate,
  jevVerdict,
  monthYear,
  reporterHistory,
  trustLevelLabel,
} from '@/components/moderation/copy'
import type { Reporter, ReviewItem } from '@/components/moderation/types'

const buildReporter = (
  numReports: number,
  numDismissedReports: number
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
  record: null,
  reporter: null,
  createdAt: '2026-12-03T08:56:35Z',
  ...overrides,
})

test('reporterHistory counts reports and dismissals', () => {
  expect(reporterHistory(buildReporter(1, 0))).toBe('1 report, none dismissed')
  expect(reporterHistory(buildReporter(3, 1))).toBe('3 reports, 1 dismissed')
  expect(
    reporterHistory({ ...buildReporter(1, 0), numReports: null })
  ).toBeNull()
})

test('jevVerdict names the problem and gives the score as a percentage', () => {
  expect(jevVerdict(buildItem())).toBe('Spam, 93%')
  expect(jevVerdict(buildItem({ flaggedQuestion: 'abuse', score: 0.8 }))).toBe(
    'Abuse, 80%'
  )
  expect(jevVerdict(buildItem({ flaggedQuestion: null, score: null }))).toBe(
    'Flagged'
  )
})

test('flaggedTextLabel says what the text was', () => {
  expect(
    flaggedTextLabel(
      buildItem({ record: { label: 'Solution comment', url: null } })
    )
  ).toBe('Solution comment')
  expect(flaggedTextLabel(buildItem())).toBe('Never posted')
})

test('dates read naturally', () => {
  expect(formatDate('2026-12-03T08:56:35Z')).toBe('3 Dec 2026')
  expect(monthYear('2023-08-21T16:49:51Z')).toBe('Aug 2023')
})

test('trustLevelLabel names each level', () => {
  expect(trustLevelLabel('untrusted')).toBe('Untrusted')
  expect(trustLevelLabel('maturing')).toBe('Maturing')
  expect(trustLevelLabel('trusted')).toBe('Trusted')
})
