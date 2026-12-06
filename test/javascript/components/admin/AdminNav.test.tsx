import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { AdminNav, type AdminNavProps } from '@/components/admin/AdminNav'

// Inertia's Link needs a running Inertia app. This marks the links it would
// handle, so the test can tell them from plain links.
jest.mock('@inertiajs/react', () => ({
  Link: ({
    children,
    ...props
  }: React.AnchorHTMLAttributes<HTMLAnchorElement>) => (
    <a data-inertia="true" {...props}>
      {children}
    </a>
  ),
}))

const nav: AdminNavProps = {
  overview: {
    title: 'Overview',
    icon: 'dashboard',
    url: '/admin',
    isSelected: false,
  },
  groups: [
    {
      title: 'Moderation',
      items: [
        {
          title: 'Users to check',
          icon: 'lock',
          url: '/moderation/review/users',
          isSelected: true,
          isExternal: false,
          count: 1234,
        },
        {
          title: 'Posts to check',
          icon: 'comment',
          url: '/moderation/review/posts',
          isSelected: false,
          isExternal: false,
          count: 0,
        },
      ],
    },
  ],
}

test('shows each group, marks the current page and shows the counts to do', () => {
  render(<AdminNav {...nav} />)

  expect(
    screen.getByRole('heading', { name: 'Moderation' })
  ).toBeInTheDocument()
  const current = screen.getByRole('link', { name: /Users to check/ })
  expect(current).toHaveAttribute('aria-current', 'page')
  expect(current).toHaveClass('selected')
  expect(screen.getByLabelText('1234 to do')).toHaveTextContent('1,234')
  const other = screen.getByRole('link', { name: 'Posts to check' })
  expect(other).not.toHaveAttribute('aria-current')
  expect(screen.queryByLabelText('0 to do')).not.toBeInTheDocument()
})

test('only the pages rendered with Inertia are Inertia links', () => {
  render(<AdminNav {...nav} />)

  expect(screen.getByRole('link', { name: 'Posts to check' })).toHaveAttribute(
    'data-inertia'
  )
  expect(screen.getByRole('link', { name: 'Overview' })).not.toHaveAttribute(
    'data-inertia'
  )
})
