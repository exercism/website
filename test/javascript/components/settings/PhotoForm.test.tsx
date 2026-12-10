import React from 'react'
import { screen, waitFor } from '@testing-library/react'
import { QueryClient } from '@tanstack/react-query'
import { render } from '../../test-utils'
import userEvent from '@testing-library/user-event'
import { rest } from 'msw'
import { setupServer } from 'msw/node'
import '@testing-library/jest-dom/extend-expect'
import PhotoForm from '@/components/settings/PhotoForm'
import { TestQueryCache } from '../../support/TestQueryCache'
import type { Flair } from '@/components/types'

const LINKS = {
  update: 'https://exercism.test/api/v2/user',
  delete: 'https://exercism.test/api/v2/user/profile_photo',
  insiders: '/insiders',
}

const USER = {
  handle: 'jane',
  avatarUrl: 'https://exercism.test/avatar.png',
  hasAvatar: true,
  flair: 'founder' as Flair,
}

let body: unknown = null
let responseStatus = 200

const server = setupServer(
  rest.patch(LINKS.update, async (req, res, ctx) => {
    body = req.body
    return responseStatus === 200
      ? res(ctx.status(200), ctx.json({}))
      : res(
          ctx.status(responseStatus),
          ctx.json({
            error: {
              type: 'invalid_flair',
              message: 'You can only show a flair you hold',
            },
          })
        )
  })
)

beforeAll(() => server.listen())
afterAll(() => server.close())

beforeEach(() => {
  body = null
  responseStatus = 200
})

const renderForm = (
  user = USER,
  flairs: Flair[] = ['founder', 'top_oss_contributor', 'insider']
) => render(<PhotoForm defaultUser={user} flairs={flairs} links={LINKS} />)

test('shows the flair being shown, under a Photo and Flair heading', () => {
  renderForm()

  expect(
    screen.getByRole('heading', { name: 'Photo and Flair' })
  ).toBeInTheDocument()
  expect(screen.getByText('Flair')).toBeInTheDocument()
  expect(
    screen.getByText('Choose which flair appears next to your avatar')
  ).toBeInTheDocument()
  expect(screen.getByRole('button', { name: /Exercism founder/ })).toBeVisible()
})

test('saves a new choice straight away', async () => {
  renderForm()

  await userEvent.click(
    screen.getByRole('button', { name: /Exercism founder/ })
  )
  await userEvent.click(screen.getByRole('radio', { name: 'Top Contributor' }))

  await waitFor(() =>
    expect(body).toEqual({ user: { flair: 'top_oss_contributor' } })
  )
  expect(screen.getByRole('button', { name: /Top Contributor/ })).toBeVisible()
  expect(await screen.findByText('Saved')).toBeInTheDocument()
})

test('lists only the flairs the user holds', async () => {
  renderForm(USER, ['founder', 'insider'])

  await userEvent.click(
    screen.getByRole('button', { name: /Exercism founder/ })
  )

  expect(screen.getAllByRole('radio')).toHaveLength(2)
  expect(
    screen.queryByRole('radio', { name: 'Top Contributor' })
  ).not.toBeInTheDocument()
})

test("updates the cached identity, so the user's avatars show the new flair", async () => {
  const queryClient = new QueryClient()
  queryClient.setQueryData(['user-identity', 'jane'], {
    handle: 'jane',
    flair: 'founder',
  })

  render(
    <TestQueryCache queryClient={queryClient}>
      <PhotoForm
        defaultUser={USER}
        flairs={['founder', 'insider']}
        links={LINKS}
      />
    </TestQueryCache>
  )

  await userEvent.click(
    screen.getByRole('button', { name: /Exercism founder/ })
  )
  await userEvent.click(screen.getByRole('radio', { name: 'Insider' }))

  await waitFor(() =>
    expect(queryClient.getQueryData(['user-identity', 'jane'])).toEqual({
      handle: 'jane',
      flair: 'insider',
    })
  )
})

test('shows the error and goes back to the saved flair if saving fails', async () => {
  responseStatus = 400
  renderForm()

  await userEvent.click(
    screen.getByRole('button', { name: /Exercism founder/ })
  )
  await userEvent.click(screen.getByRole('radio', { name: 'Insider' }))

  await waitFor(() =>
    expect(
      screen.getByRole('button', { name: /Exercism founder/ })
    ).toBeVisible()
  )
  expect(
    await screen.findByText('You can only show a flair you hold')
  ).toBeInTheDocument()
})

test('points a user with no flair to Insiders', () => {
  renderForm({ ...USER, flair: null as unknown as Flair }, [])

  expect(screen.queryByRole('button', { name: /Exercism founder/ })).toBeNull()
  expect(screen.getByText(/No flair currently available\./)).toBeInTheDocument()
  expect(screen.getByRole('link', { name: 'Join Insiders' })).toHaveAttribute(
    'href',
    '/insiders'
  )
})
