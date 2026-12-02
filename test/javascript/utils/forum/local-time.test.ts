import {
  buildTimeTag,
  formatLocalTime,
  localizeTimes,
} from '@/utils/forum/local-time'

// The author's and the reader's time zone.
process.env.TZ = 'Asia/Tokyo'

describe('buildTimeTag', () => {
  it("stores the author's local time in UTC, with UTC text", () => {
    expect(buildTimeTag('2026-12-02', '19:00')).toBe(
      '<time datetime="2026-12-02T10:00:00Z">2 Dec 2026, 10:00 UTC</time>'
    )
  })

  it('moves to the UTC date when the time zone crosses midnight', () => {
    expect(buildTimeTag('2026-12-02', '08:30')).toBe(
      '<time datetime="2026-12-01T23:30:00Z">1 Dec 2026, 23:30 UTC</time>'
    )
  })

  it('stores a date without a time as a date', () => {
    expect(buildTimeTag('2026-12-02', null)).toBe(
      '<time datetime="2026-12-02">2 Dec 2026</time>'
    )
  })

  it('refuses a date it cannot read', () => {
    expect(() => buildTimeTag('next week', null)).toThrow()
  })
})

describe('formatLocalTime', () => {
  it("shows a date-time in the reader's time zone", () => {
    expect(formatLocalTime('2026-12-02T10:00:00Z', 'en-GB', 'Asia/Tokyo')).toBe(
      '2 Dec 2026, 19:00 GMT+9'
    )
  })

  it('shows a date as written, whatever the time zone', () => {
    expect(formatLocalTime('2026-12-02', 'en-GB')).toBe('2 Dec 2026')
  })

  it('returns null for a value it cannot read', () => {
    expect(formatLocalTime('soon', 'en-GB')).toBeNull()
  })
})

describe('localizeTimes', () => {
  it('rewrites each time once, and keeps the UTC text in the title', () => {
    const root = document.createElement('div')
    root.innerHTML =
      '<p><time datetime="2026-12-02T10:00:00Z">2 Dec 2026, 10:00 UTC</time> and <time>plain</time></p>'

    localizeTimes(root)
    localizeTimes(root)

    const [time, plain] = Array.from(root.querySelectorAll('time'))
    expect(time.textContent).not.toBe('2 Dec 2026, 10:00 UTC')
    expect(time.textContent).toContain('2026')
    expect(time.title).toBe('2 Dec 2026, 10:00 UTC')
    expect(plain.textContent).toBe('plain')
  })
})
