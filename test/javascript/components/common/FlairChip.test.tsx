import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { FlairChip } from '@/components/common/FlairChip'

jest.mock('@/utils/assets', () => ({ assetUrl: (path: string) => path }))

test('shows the flair icon, named by its title', () => {
  render(<FlairChip flair="moderator" />)

  const icon = screen.getByAltText('Forum moderator')
  expect(icon.getAttribute('src')).toContain('flair-moderator')
})

test('shows the hover card on focus', async () => {
  render(<FlairChip flair="founder" />)

  userEvent.tab()

  expect(await screen.findByRole('tooltip')).toHaveTextContent(
    'Here since the very first exercise'
  )
})

test('shows how rare the flair is', async () => {
  render(<FlairChip flair="top_oss_contributor" />)

  userEvent.tab()

  expect(await screen.findByRole('tooltip')).toHaveTextContent(
    'Under 0.01% of Exercism users achieve this'
  )
})

test('shows a rarity line of its own for a very rare flair', async () => {
  render(<FlairChip flair="founder" />)

  userEvent.tab()

  expect(await screen.findByRole('tooltip')).toHaveTextContent(
    "There's only two of these!"
  )
})

test('shows the lifetime Insider card', async () => {
  render(<FlairChip flair="lifetime_insider" />)

  userEvent.tab()

  expect(await screen.findByRole('tooltip')).toHaveTextContent(
    'Insider for life, with extra sparkle'
  )
})

test('renders nothing for an unknown flair', () => {
  const { container } = render(<FlairChip flair={'unknown' as never} />)

  expect(container).toBeEmptyDOMElement()
})
