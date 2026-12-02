/**
 * Dates and times written into posts. The composer stores each one as a
 * <time> in UTC, with readable UTC text inside. When a post is shown, the
 * browser rewrites that text in the reader's own locale and time zone, so
 * everyone sees the same moment in their local time.
 */

const MONTHS = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
]

const DATE_ONLY = /^\d{4}-\d{2}-\d{2}$/

function pad(value: number): string {
  return String(value).padStart(2, '0')
}

// "2026-12-02" from a Date, in the browser's own time zone.
export function localDateValue(date: Date): string {
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(
    date.getDate()
  )}`
}

// "10:00" from a Date, in the browser's own time zone.
export function localTimeValue(date: Date): string {
  return `${pad(date.getHours())}:${pad(date.getMinutes())}`
}

// The HTML for a date ("2026-12-02") and an optional time ("10:00"), both in
// the author's time zone. For example, 19:00 on 2 December in Tokyo becomes
// <time datetime="2026-12-02T10:00:00Z">2 Dec 2026, 10:00 UTC</time>.
export function buildTimeTag(date: string, time: string | null): string {
  if (!DATE_ONLY.test(date)) {
    throw new Error(`Invalid date: ${date}`)
  }
  if (!time) {
    const [year, month, day] = date.split('-').map(Number)
    return `<time datetime="${date}">${day} ${MONTHS[month - 1]} ${year}</time>`
  }

  // Without a zone, the browser reads the date and time as its own local time.
  const moment = new Date(`${date}T${time}`)
  if (isNaN(moment.getTime())) {
    throw new Error(`Invalid time: ${time}`)
  }
  const iso = moment.toISOString().replace(/\.\d{3}Z$/, 'Z')
  const text = `${moment.getUTCDate()} ${
    MONTHS[moment.getUTCMonth()]
  } ${moment.getUTCFullYear()}, ${pad(moment.getUTCHours())}:${pad(
    moment.getUTCMinutes()
  )} UTC`
  return `<time datetime="${iso}">${text}</time>`
}

// The text a reader sees for a <time>'s datetime, in their locale and time
// zone. Null if the value can't be read, so the UTC text stays.
export function formatLocalTime(
  datetime: string,
  locale?: string,
  timeZone?: string
): string | null {
  if (DATE_ONLY.test(datetime)) {
    // A date has no time zone, so it is shown as written.
    const date = new Date(`${datetime}T00:00:00Z`)
    if (isNaN(date.getTime())) {
      return null
    }
    return new Intl.DateTimeFormat(locale, {
      year: 'numeric',
      month: 'short',
      day: 'numeric',
      timeZone: 'UTC',
    }).format(date)
  }

  const moment = new Date(datetime)
  if (isNaN(moment.getTime())) {
    return null
  }
  return new Intl.DateTimeFormat(locale, {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
    timeZoneName: 'short',
    timeZone,
  }).format(moment)
}

// Rewrites each <time datetime> inside `root` in the reader's locale and time
// zone. The UTC text moves to the title, so it can still be seen on hover.
export function localizeTimes(root: ParentNode): void {
  root.querySelectorAll<HTMLTimeElement>('time[datetime]').forEach((node) => {
    if (node.dataset.localized === 'true') {
      return
    }
    const text = formatLocalTime(node.getAttribute('datetime') ?? '')
    if (text === null) {
      return
    }
    node.title = node.textContent ?? ''
    node.textContent = text
    node.dataset.localized = 'true'
  })
}
