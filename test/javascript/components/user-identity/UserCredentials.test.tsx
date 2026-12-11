/* eslint-disable testing-library/no-container, testing-library/no-node-access -- The divider has no accessible role. */
import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import {
  UserCredentials,
  formatReputation,
} from '@/components/user-identity/UserCredentials'
import flairCopy from '@/i18n/en/components-common-FlairChip.tsx'
import reputationCopy from '@/i18n/en/components-user-identity-UserReputation.tsx'

jest.mock('@/utils/assets', () => ({ assetUrl: (path: string) => path }))

beforeEach(() => {
  document.head.innerHTML = ''
})

function setLocale(locale: string) {
  document.head.innerHTML = `<meta name="exercism-locale" content="${locale}">`
}

test('shows the reputation in short form with the gold icon', () => {
  render(<UserCredentials reputation={9800} flairs={[]} />)

  const icon = screen.getByAltText('Reputation')
  expect(icon.getAttribute('src')).toContain('reputation-gold')
  expect(icon.parentElement).toHaveTextContent('9.8k')
})

test('shows an icon for each flair, in order', () => {
  render(
    <UserCredentials
      reputation={1714}
      flairs={['staff', 'top_oss_contributor', 'lifetime_insider']}
    />
  )

  const icons = screen
    .getAllByRole('img')
    .map((img) => img.getAttribute('alt'))
    .filter((alt) => alt !== 'Reputation')
  expect(icons).toEqual([
    flairCopy.flairs.staff.title,
    flairCopy.flairs.top_oss_contributor.title,
    flairCopy.flairs.lifetime_insider.title,
  ])
})

test('has a divider only when there are flairs', () => {
  const { container, rerender } = render(
    <UserCredentials reputation={10} flairs={[]} />
  )
  expect(container.querySelector('[aria-hidden="true"]')).toBeNull()

  rerender(<UserCredentials reputation={10} flairs={['insider']} />)
  expect(container.querySelector('[aria-hidden="true"]')).not.toBeNull()
})

test('leaves out flairs it has no icon for', () => {
  render(
    <UserCredentials reputation={10} flairs={['unknown' as never, 'insider']} />
  )

  expect(screen.getAllByRole('img')).toHaveLength(2)
})

test('opens the reputation card on focus', async () => {
  render(<UserCredentials reputation={9800} flairs={['insider']} />)

  userEvent.tab()

  const card = await screen.findByRole('tooltip')
  expect(card).toHaveTextContent(reputationCopy.hoverCard.title)
  expect(card).toHaveTextContent('9.8k reputation')
})

test('opens a flair card on focus', async () => {
  render(<UserCredentials reputation={9800} flairs={['moderator']} />)

  userEvent.tab()
  userEvent.tab()

  expect(await screen.findByRole('tooltip')).toHaveTextContent(
    flairCopy.flairs.moderator.title
  )
})

test('shortens the reputation in the page locale', () => {
  expect(formatReputation(312)).toBe('312')
  expect(formatReputation(9800)).toBe('9.8k')

  setLocale('fr')
  expect(formatReputation(9800)).toBe('9,8 k')

  setLocale('de')
  expect(formatReputation(9800)).toBe('9800')
})
