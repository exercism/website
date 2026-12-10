import { withCount } from '@/utils/menu-item-count'

const item = (badge = '') => `<a href="/messages">Messages${badge}</a>`

test('changes the count in the badge', () => {
  expect(
    withCount(item('<span class="unread-count" title="Unread">3</span>'), 2)
  ).toBe(item('<span class="unread-count" title="Unread">2</span>'))
})

test('takes the badge away at 0', () => {
  expect(withCount(item('<span class="unread-count">3</span>'), 0)).toBe(item())
})

test('adds a badge when there was none', () => {
  expect(withCount(item(), 4)).toBe(item('<span class="unread-count">4</span>'))
})
