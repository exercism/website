import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { UserAvatar } from '@/components/user-identity/UserAvatar'

jest.mock('@/utils/assets', () => ({ assetUrl: (path: string) => path }))

function mockFetch(flair: string | null) {
  global.fetch = jest.fn().mockResolvedValue({
    ok: true,
    json: async () => ({
      handle: 'iHiD',
      avatar_url: 'https://exercism.test/avatar',
      flair,
      has_profile: true,
      reputation: { total: '1', tracks: {} },
    }),
  }) as never
}

function renderAvatar(props: { flair?: boolean } = {}) {
  return render(
    <QueryClientProvider client={new QueryClient()}>
      <UserAvatar handle="iHiD" {...props} />
    </QueryClientProvider>
  )
}

test('draws the flair icon on the avatar', async () => {
  mockFetch('top_oss_contributor')

  renderAvatar()

  const icon = await screen.findByAltText("Top Contributor's flair.")
  expect(icon).toHaveAttribute('title', 'Top Contributor')
  expect(icon.getAttribute('src')).toContain('flair-top-oss-contributor')
})

test('founders show the same icon as on Rails pages', async () => {
  mockFetch('founder')

  renderAvatar()

  const icon = await screen.findByTitle('Exercism founder')
  expect(icon.getAttribute('src')).toContain('flair-staff')
})

test('draws no flair circle without a flair', async () => {
  mockFetch(null)

  renderAvatar()

  await screen.findByAltText('Uploaded avatar of iHiD')
  expect(screen.getAllByRole('img')).toHaveLength(1)
})

test('draws no flair circle when asked not to', async () => {
  mockFetch('staff')

  renderAvatar({ flair: false })

  await screen.findByAltText('Uploaded avatar of iHiD')
  expect(screen.getAllByRole('img')).toHaveLength(1)
})
