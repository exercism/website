import { distanceToReveal } from '@/utils/forum/footnotes'

// The visible area runs from 100 to 800, and the target keeps 16 from each edge.
const area = { top: 100, bottom: 800 }

describe('distanceToReveal', () => {
  test('a target already in view needs no scroll', () => {
    expect(distanceToReveal({ top: 300, bottom: 340 }, area)).toBe(0)
  })

  test('a target below the area is brought up to its bottom edge', () => {
    expect(distanceToReveal({ top: 1500, bottom: 1540 }, area)).toBe(756)
  })

  test('a target above the area is brought down to its top edge', () => {
    expect(distanceToReveal({ top: -400, bottom: -360 }, area)).toBe(-516)
  })

  test('a target under the sticky header counts as hidden', () => {
    expect(distanceToReveal({ top: 90, bottom: 130 }, area)).toBe(-26)
  })

  test('a target taller than the area is shown from its top', () => {
    expect(distanceToReveal({ top: 900, bottom: 2000 }, area)).toBe(784)
  })
})
