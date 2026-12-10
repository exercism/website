import {
  showNotificationsCountInTitle,
  titleWithCount,
} from '@/utils/notifications-title'

// MutationObserver callbacks run as microtasks
const flushObserver = () => new Promise((resolve) => setTimeout(resolve, 0))

describe('titleWithCount', () => {
  test('puts the count in front of the title', () => {
    expect(titleWithCount('Exercism', 3)).toBe('(3) Exercism')
  })

  test('replaces a count already in the title', () => {
    expect(titleWithCount('(3) Exercism', 12)).toBe('(12) Exercism')
  })

  test('removes the count when there are no unread notifications', () => {
    expect(titleWithCount('(3) Exercism', 0)).toBe('Exercism')
  })

  test('has no count when the count is missing', () => {
    expect(titleWithCount('(3) Exercism', undefined as unknown as number)).toBe(
      'Exercism'
    )
  })

  test('shows 99+ for more than 99 unread notifications', () => {
    expect(titleWithCount('Exercism', 99)).toBe('(99) Exercism')
    expect(titleWithCount('Exercism', 100)).toBe('(99+) Exercism')
  })

  test('replaces a 99+ count already in the title', () => {
    expect(titleWithCount('(99+) Exercism', 4)).toBe('(4) Exercism')
    expect(titleWithCount('(99+) Exercism', 0)).toBe('Exercism')
  })
})

describe('showNotificationsCountInTitle', () => {
  beforeEach(() => {
    document.head.innerHTML = '<title>Exercism</title>'
  })

  afterEach(() => {
    showNotificationsCountInTitle(0)
  })

  test('shows the count in the title', () => {
    showNotificationsCountInTitle(2)

    expect(document.title).toBe('(2) Exercism')
  })

  test('puts the count back when a page sets a new title', async () => {
    showNotificationsCountInTitle(2)

    document.title = 'Dashboard'
    await flushObserver()

    expect(document.title).toBe('(2) Dashboard')
  })

  test('puts the count back when a page replaces the title element', async () => {
    showNotificationsCountInTitle(2)

    document.head.innerHTML = '<title>Tracks</title>'
    await flushObserver()

    expect(document.title).toBe('(2) Tracks')
  })

  test('keeps one count when the new title already has one', async () => {
    showNotificationsCountInTitle(2)

    document.title = '(5) Dashboard'
    await flushObserver()

    expect(document.title).toBe('(2) Dashboard')
  })
})
