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
