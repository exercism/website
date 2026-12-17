import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { router } from '@inertiajs/react'
import Index from '@/pages/Moderation/Users/Index'
import type { PageMeta } from '@/inertia/PageHead'

jest.mock('@inertiajs/react', () => ({
  Link: ({ href, children }) => <a href={href}>{children}</a>,
  router: { get: jest.fn() },
}))
jest.mock('@/inertia/PageHead', () => ({ PageHead: () => null }))
jest.mock('@/components/moderation/ModerationLayout', () => ({
  ModerationLayout: () => null,
}))
jest.mock('@/hooks/moderation/use-moderation-action', () => ({
  useModerationAction: () => ({ isRunning: false, run: jest.fn() }),
}))

const mockGet = router.get as jest.Mock

beforeEach(() => mockGet.mockReset())

const user = {
  handle: 'spam-king',
  name: 'Alan',
  latestActionAt: null,
  links: { profile: '/profiles/spam-king', enable: '/enable' },
}

const renderPage = (props: Partial<React.ComponentProps<typeof Index>> = {}) =>
  render(
    <Index
      users={{
        results: [user],
        meta: { currentPage: 2, totalCount: 120, totalPages: 3 },
      }}
      recentActions={[]}
      sort={{ column: 'handle', direction: 'asc' }}
      criteria={null}
      links={{ self: '/moderation/users', disable: '/disable' }}
      meta={{} as PageMeta}
      {...props}
    />
  )

const search = () =>
  screen.getByRole('searchbox', {
    name: 'Search disabled users by handle or name',
  })

test('a user without a public profile is bold text, with no link', () => {
  renderPage({
    users: {
      results: [{ ...user, links: { ...user.links, profile: null } }],
      meta: { currentPage: 1, totalCount: 1, totalPages: 1 },
    },
  })

  expect(screen.getByText('spam-king').tagName).toBe('STRONG')
  expect(
    screen.queryByRole('link', { name: 'spam-king' })
  ).not.toBeInTheDocument()
})

test('a search goes to the first page and keeps the sort', async () => {
  renderPage()

  await userEvent.type(search(), ' spam & eggs {enter}')

  expect(mockGet).toHaveBeenCalledWith(
    '/moderation/users?sort=handle&dir=asc&criteria=spam+%26+eggs',
    {},
    { preserveState: true, preserveScroll: true }
  )
})

test('an empty search lists everyone again', async () => {
  renderPage({ criteria: 'spam', sort: { column: null, direction: null } })
  expect(search()).toHaveValue('spam')

  await userEvent.clear(search())
  await userEvent.click(screen.getByRole('button', { name: 'Search' }))

  expect(mockGet.mock.calls[0][0]).toEqual('/moderation/users')
})

test('the sort and page links keep the search', () => {
  renderPage({ criteria: 'spam' })

  expect(screen.getByRole('link', { name: 'Handle' })).toHaveAttribute(
    'href',
    '/moderation/users?sort=handle&dir=desc&criteria=spam'
  )
  expect(screen.getByRole('link', { name: 'Next' })).toHaveAttribute(
    'href',
    '/moderation/users?page=3&sort=handle&dir=asc&criteria=spam'
  )
})

test('says when nobody matches the search', () => {
  const users = {
    results: [],
    meta: { currentPage: 1, totalCount: 0, totalPages: 0 },
  }
  const { rerender } = renderPage({ users, criteria: 'spam' })

  expect(
    screen.getByText('No disabled users match your search.')
  ).toBeInTheDocument()
  rerender(<></>)

  renderPage({ users })
  expect(screen.getByText('Nobody is disabled.')).toBeInTheDocument()
})
