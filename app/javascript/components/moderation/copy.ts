import { timeFormat } from '@/utils/time'
import type { Reporter, ReviewItem, TrustLevel } from './types'

const JEV_VERDICTS: Record<string, string> = {
  spam: 'Spam',
  abuse: 'Abuse',
  inappropriate: 'Inappropriate',
  offtopic: 'Off-topic',
}

const TRUST_LEVELS: Record<TrustLevel, string> = {
  untrusted: 'Untrusted',
  maturing: 'Maturing',
  trusted: 'Trusted',
}

export function trustLevelLabel(trustLevel: TrustLevel): string {
  return TRUST_LEVELS[trustLevel]
}

// The pages show dates only once they have hydrated (see LocalTime), in a box
// that keeps this much room for each format, so nothing moves when they
// appear. The formats with letters in them are a little narrower than one `ch`
// a character.
export const MONTH_YEAR_WIDTH = '7ch'
export const DATE_WIDTH = '10ch'
export const DATE_TIME_WIDTH = '15ch'
// fromNow gives "3 days ago" or "a few seconds ago"
export const FROM_NOW_WIDTH = '11ch'

// "Aug 2023"
export function monthYear(iso: string): string {
  return timeFormat(iso, 'MMM YYYY')
}

// "3 Dec 2026"
export function formatDate(iso: string): string {
  return timeFormat(iso, 'D MMM YYYY')
}

// "3 Dec 2026, 08:56"
export function formatDateTime(iso: string): string {
  return timeFormat(iso, 'D MMM YYYY, HH:mm')
}

export function pluralize(count: number, noun: string): string {
  return `${count.toLocaleString('en')} ${noun}${count === 1 ? '' : 's'}`
}

// "4 reports, 1 dismissed"
export function reporterHistory(reporter: Reporter): string | null {
  if (reporter.numReports === null || reporter.numDismissedReports === null)
    return null

  return `${pluralize(reporter.numReports, 'report')}, ${
    reporter.numDismissedReports === 0
      ? 'none'
      : reporter.numDismissedReports.toLocaleString('en')
  } dismissed`
}

// "Spam, 93%"
export function jevVerdict(item: ReviewItem): string {
  const verdict = JEV_VERDICTS[item.flaggedQuestion ?? ''] ?? 'Flagged'
  if (item.score === null) return verdict

  return `${verdict}, ${Math.round(item.score * 100)}%`
}
