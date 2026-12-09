import React from 'react'
import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { UserReputation } from '@/components/user-identity/UserReputation'
import { UserProfileLink } from '@/components/user-identity/UserProfileLink'
import { userIdentityUrl } from '@/components/user-identity/useUserIdentity'

const PAYLOAD = {
  handle: 'iHiD',
  avatar_url: 'https://exercism.test/avatar',
  flair: 'insider',
  has_profile: true,
  reputation: {
    total: '12.4k',
    tracks: { ruby: 840, 'c-sharp': 12 },
  },
}

function mockFetch() {
  const fetchMock = jest.fn().mockResolvedValue({
    ok: true,
    json: async () => PAYLOAD,
  })
  global.fetch = fetchMock as never
  return fetchMock
}

beforeEach(() => {
  document.head.innerHTML = ''
})

test('renders the total reputation', async () => {
  mockFetch()

  render(<UserReputation handle="iHiD" />)

  await screen.findByText('12.4k')
})

test('explains reputation in a hover card when asked', async () => {
  mockFetch()

  render(<UserReputation handle="iHiD" hoverCard />)

  await screen.findByText('12.4k')
  userEvent.tab()

  const card = await screen.findByRole('tooltip')
  expect(card).toHaveTextContent('12.4k reputation')
  expect(card).toHaveTextContent('Earned by helping others learn')
})

test('renders track-scoped reputation, with slugs left un-camelized', async () => {
  mockFetch()

  render(<UserReputation handle="iHiD" track="c-sharp" plain />)

  await screen.findByText('12')
})

test('links to the profile when the user has one', async () => {
  mockFetch()

  render(<UserProfileLink handle="iHiD" text="iHiD's solution" />)

  await waitFor(() =>
    expect(
      screen.getByRole('link', { name: "iHiD's solution" })
    ).toHaveAttribute('href', '/profiles/iHiD')
  )
})

describe('query client', () => {
  afterEach(() => {
    Reflect.deleteProperty(window, 'queryClient')
  })

  test('uses the client from context when there is one', async () => {
    mockFetch()
    const contextClient = new QueryClient()
    window.queryClient = new QueryClient()

    render(
      <QueryClientProvider client={contextClient}>
        <UserReputation handle="iHiD" />
      </QueryClientProvider>
    )

    await screen.findByText('12.4k')
    expect(contextClient.getQueryData(['user-identity', 'iHiD'])).toBeDefined()
    expect(window.queryClient.getQueryData(['user-identity', 'iHiD'])).toBe(
      undefined
    )
  })

  test('falls back to window.queryClient outside a provider', async () => {
    mockFetch()
    window.queryClient = new QueryClient()

    render(<UserReputation handle="iHiD" />)

    await screen.findByText('12.4k')
    expect(
      window.queryClient.getQueryData(['user-identity', 'iHiD'])
    ).toBeDefined()
  })
})

describe('cache busting', () => {
  test('uses a clean url for other users', () => {
    expect(userIdentityUrl('someone-else')).toEqual(
      '/api/v2/users/someone-else'
    )
  })

  test('busts the cache at minute granularity for the current user', () => {
    const meta = document.createElement('meta')
    meta.name = 'user-handle'
    meta.content = 'iHiD'
    document.head.appendChild(meta)

    expect(userIdentityUrl('iHiD')).toEqual(
      `/api/v2/users/iHiD?t=${Math.floor(Date.now() / 60000)}`
    )
  })
})
