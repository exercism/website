/**
 * Dates and times written into posts. The composer stores each one as a
 * <time> in UTC, with readable UTC text inside. When a post is shown, the
 * browser rewrites that text in the reader's own locale and time zone, so
 * everyone sees the same moment in their local time.
 */

// The UTC text goes into the post, so its month names stay in English.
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

// The browser's own time zone, such as "Asia/Tokyo".
export function browserTimeZone(): string {
  return Intl.DateTimeFormat().resolvedOptions().timeZone
}

// The date and time a clock in `timeZone` shows at `moment`.
function clockIn(moment: Date, timeZone: string) {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone,
    hourCycle: 'h23',
    year: 'numeric',
    month: 'numeric',
    day: 'numeric',
    hour: 'numeric',
    minute: 'numeric',
    second: 'numeric',
  }).formatToParts(moment)
  const part = (type: Intl.DateTimeFormatPartTypes) =>
    Number(parts.find((p) => p.type === type)?.value)
  return {
    year: part('year'),
    month: part('month'),
    day: part('day'),
    hour: part('hour'),
    minute: part('minute'),
    second: part('second'),
  }
}

// "2026-12-02" from a Date, in the given time zone.
export function localDateValue(
  date: Date,
  timeZone: string = browserTimeZone()
): string {
  const clock = clockIn(date, timeZone)
  return `${clock.year}-${pad(clock.month)}-${pad(clock.day)}`
}

// "10:00" from a Date, in the given time zone.
export function localTimeValue(
  date: Date,
  timeZone: string = browserTimeZone()
): string {
  const clock = clockIn(date, timeZone)
  return `${pad(clock.hour)}:${pad(clock.minute)}`
}

// The moment when a clock in `timeZone` shows `wallTime`, where `wallTime`
// holds that date and time as if it were UTC. The first pass corrects by the
// zone's offset. The second pass corrects again if that moment falls on the
// other side of a daylight saving change.
function momentIn(wallTime: Date, timeZone: string): Date {
  let moment = wallTime.getTime()
  for (let pass = 0; pass < 2; pass++) {
    const clock = clockIn(new Date(moment), timeZone)
    const shown = Date.UTC(
      clock.year,
      clock.month - 1,
      clock.day,
      clock.hour,
      clock.minute,
      clock.second
    )
    moment += wallTime.getTime() - shown
  }
  return new Date(moment)
}

// The HTML for a date ("2026-12-02") and an optional time ("10:00"), both in
// the author's time zone. For example, 19:00 on 2 December in Tokyo becomes
// <time datetime="2026-12-02T10:00:00Z">2 Dec 2026, 10:00 UTC</time>.
export function buildTimeTag(
  date: string,
  time: string | null,
  timeZone: string = browserTimeZone()
): string {
  if (!DATE_ONLY.test(date)) {
    throw new Error(`Invalid date: ${date}`)
  }
  if (!time) {
    const [year, month, day] = date.split('-').map(Number)
    return `<time datetime="${date}">${day} ${MONTHS[month - 1]} ${year}</time>`
  }

  const wallTime = new Date(`${date}T${time}Z`)
  if (isNaN(wallTime.getTime())) {
    throw new Error(`Invalid time: ${time}`)
  }
  const moment = momentIn(wallTime, timeZone)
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
export function localizeTimes(
  root: ParentNode,
  locale?: string,
  timeZone?: string
): void {
  root.querySelectorAll<HTMLTimeElement>('time[datetime]').forEach((node) => {
    if (node.dataset.localized === 'true') {
      return
    }
    const text = formatLocalTime(
      node.getAttribute('datetime') ?? '',
      locale,
      timeZone
    )
    if (text === null) {
      return
    }
    node.title = node.textContent ?? ''
    node.textContent = text
    node.dataset.localized = 'true'
  })
}
