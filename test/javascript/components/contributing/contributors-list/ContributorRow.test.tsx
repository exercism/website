import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { ContributorRow } from '@/components/contributing/contributors-list/ContributorRow'
import type { Contributor } from '@/components/types'
import copy from '@/i18n/en/components-common-FlairChip.tsx'

jest.mock('@/utils/assets', () => ({ assetUrl: (path: string) => path }))

const contributor: Contributor = {
  rank: 1,
  avatarUrl: 'https://exercism.test/avatar.png',
  handle: 'erik',
  flair: 'staff',
  flairs: ['staff', 'moderator'],
  activity: '1 PR created',
  reputation: '12',
  links: { profile: 'https://exercism.test/profiles/erik' },
}

test('shows a chip for each flair', () => {
  render(<ContributorRow contributor={contributor} />)

  expect(screen.getByAltText(copy.flairs.staff.title)).toBeInTheDocument()
  expect(screen.getByAltText(copy.flairs.moderator.title)).toBeInTheDocument()
})

test('shows no chips when the contributor has no flairs', () => {
  render(<ContributorRow contributor={{ ...contributor, flairs: [] }} />)

  expect(screen.queryByAltText(copy.flairs.staff.title)).not.toBeInTheDocument()
})

test('links the handle to the profile, with the chips outside the link', () => {
  render(<ContributorRow contributor={contributor} />)

  const link = screen.getByRole('link', { name: 'erik' })
  expect(link).toHaveAttribute('href', 'https://exercism.test/profiles/erik')
  expect(link).not.toContainElement(
    screen.getByAltText(copy.flairs.staff.title)
  )
})

test('opens a flair hover card from the keyboard', async () => {
  render(<ContributorRow contributor={contributor} />)

  userEvent.tab()
  userEvent.tab()

  expect(await screen.findByRole('tooltip')).toHaveTextContent(
    copy.flairs.staff.title
  )
})

test('shows the handle as text when there is no profile', () => {
  render(<ContributorRow contributor={{ ...contributor, links: {} }} />)

  expect(screen.queryByRole('link')).not.toBeInTheDocument()
  expect(screen.getByText('erik')).toBeInTheDocument()
})
