import { formatCount, pluralize } from '@/utils/forum/format'

describe('formatCount and pluralize', () => {
  it('shortens thousands', () => {
    expect(formatCount(999)).toBe('999')
    expect(formatCount(1234)).toBe('1.2k')
    expect(formatCount(12345)).toBe('12k')
  })

  it('uses the singular for one', () => {
    expect(pluralize(1, 'reply', 'replies')).toBe('1 reply')
    expect(pluralize(3, 'reply', 'replies')).toBe('3 replies')
  })
})
