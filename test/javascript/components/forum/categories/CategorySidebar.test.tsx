import React from 'react'
import { render, screen } from '@testing-library/react'
import { CategorySidebar } from '@/components/forum/categories/CategorySidebar'
import type { ForumCategory } from '@/components/forum/types'

jest.mock('@inertiajs/react', () => ({
  Link: ({ only, ...props }: { only?: string[] }) => <a {...props} />,
}))

function category(
  id: number,
  name: string,
  isStaffOnly = false
): ForumCategory {
  return {
    id,
    slug: name.toLowerCase(),
    path: name.toLowerCase(),
    name,
    description: null,
    parentId: null,
    threadsCount: 1,
    isStaffOnly: isStaffOnly,
    subcategories: [],
  }
}

describe('CategorySidebar', () => {
  it('labels the staff-only categories', () => {
    render(
      <CategorySidebar
        categories={[category(1, 'General'), category(2, 'Moderation', true)]}
      />
    )

    expect(screen.getByRole('link', { name: /Moderation/ })).toHaveTextContent(
      'Moderators'
    )
    expect(screen.getByRole('link', { name: /General/ })).not.toHaveTextContent(
      'Moderators'
    )
  })

  it('marks the category being viewed', () => {
    render(
      <CategorySidebar
        categories={[category(1, 'General'), category(2, 'Help')]}
        activePath="help"
      />
    )

    expect(screen.getByRole('link', { name: /Help/ })).toHaveAttribute(
      'aria-current',
      'page'
    )
    expect(screen.getByRole('link', { name: /General/ })).not.toHaveAttribute(
      'aria-current'
    )
  })
})
