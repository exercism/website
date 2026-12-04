import React from 'react'
import { render, screen, within } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { AboutNav } from '@/components/about/AboutNav'

const props = {
  copy: {
    aboutExercism: 'About Exercism',
    ourImpact: 'Our Impact',
    team: 'Team',
    supporters: 'Supporters',
    partners: 'Partners',
  },
  links: {
    about: '/about',
    impact: '/about/impact',
    team: '/about/team',
    individualSupporters: '/about/supporters/individuals',
    partners: '/about/supporters/organisations',
  },
}

test('links to every about page', () => {
  render(<AboutNav {...props} selected="about" />)

  expect(screen.getByRole('link', { name: 'Our Impact' })).toHaveAttribute(
    'href',
    '/about/impact'
  )
  expect(screen.getByRole('link', { name: 'Partners' })).toHaveAttribute(
    'href',
    '/about/supporters/organisations'
  )
})

test('marks the selected page and scrolls it into view', () => {
  render(<AboutNav {...props} selected="team" />)

  const items = screen.getAllByRole('listitem')
  const itemFor = (name: string) =>
    items.find((item) => within(item).queryByRole('link', { name }))

  const selected = itemFor('Team')
  expect(selected).toHaveClass('selected')
  expect(selected).toHaveAttribute('data-scroll-into-view', 'X')

  const other = itemFor('About Exercism')
  expect(other).not.toHaveClass('selected')
  expect(other).not.toHaveAttribute('data-scroll-into-view')
})
