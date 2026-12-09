import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { FlairChip } from '@/components/common/FlairChip'
import copy from '@/i18n/en/components-common-FlairChip.tsx'

jest.mock('@/utils/assets', () => ({ assetUrl: (path: string) => path }))

test('shows the flair icon, named by its title', () => {
  render(<FlairChip flair="moderator" />)

  const icon = screen.getByAltText(copy.flairs.moderator.title)
  expect(icon.getAttribute('src')).toContain('flair-moderator')
})

test('shows the hover card on focus', async () => {
  render(<FlairChip flair="founder" />)

  userEvent.tab()

  expect(await screen.findByRole('tooltip')).toHaveTextContent(
    copy.flairs.founder.title
  )
})

test('shows how rare the flair is', async () => {
  render(<FlairChip flair="top_oss_contributor" />)

  userEvent.tab()

  expect(await screen.findByRole('tooltip')).toHaveTextContent(
    copy.flairs.top_oss_contributor.rarity
  )
})

test('shows a rarity line of its own for a very rare flair', async () => {
  render(<FlairChip flair="founder" />)

  userEvent.tab()

  expect(await screen.findByRole('tooltip')).toHaveTextContent(
    copy.flairs.founder.rarity
  )
})

test('shows the lifetime Insider card', async () => {
  render(<FlairChip flair="lifetime_insider" />)

  userEvent.tab()

  expect(await screen.findByRole('tooltip')).toHaveTextContent(
    copy.flairs.lifetime_insider.title
  )
})

test('renders nothing for an unknown flair', () => {
  const { container } = render(<FlairChip flair={'unknown' as never} />)

  expect(container).toBeEmptyDOMElement()
})

describe('preloading the card icon', () => {
  let requested: string[]
  const RealImage = window.Image

  beforeEach(() => {
    requested = []
    window.Image = class {
      set src(url: string) {
        requested.push(url)
      }
    } as unknown as typeof Image
  })
  afterEach(() => {
    window.Image = RealImage
  })

  test('requests the card icon before the card opens', () => {
    render(<FlairChip flair="supermentor" />)

    expect(requested).toEqual(['icons/flair-card-supermentor.svg'])
  })

  test('requests each icon once, however many chips share it', () => {
    render(
      <>
        <FlairChip flair="insider" />
        <FlairChip flair="insider" />
      </>
    )

    expect(requested).toEqual(['icons/flair-card-insider.svg'])
  })
})
