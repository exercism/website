import { formatCount } from '@/utils/forum/format'

function setPageLocale(locale: string) {
  document.head.innerHTML = `<meta name="exercism-locale" content="${locale}">`
}

afterEach(() => {
  document.head.innerHTML = ''
})

describe('formatCount', () => {
  it('shortens thousands', () => {
    expect(formatCount(999)).toBe('999')
    expect(formatCount(1234)).toBe('1.2K')
    expect(formatCount(12345)).toBe('12K')
  })

  it("follows the page's locale", () => {
    setPageLocale('fr')
    expect(formatCount(1234)).toBe('1,2 k')
  })
})
