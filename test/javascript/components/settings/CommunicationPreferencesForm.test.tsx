import React from 'react'
import { screen, waitFor } from '@testing-library/react'
import { render } from '../../test-utils'
import userEvent from '@testing-library/user-event'
import { rest } from 'msw'
import { setupServer } from 'msw/node'
import '@testing-library/jest-dom/extend-expect'
import CommunicationPreferencesForm from '@/components/settings/CommunicationPreferencesForm'

const LINKS = { update: 'https://exercism.test/settings/communication' }

const PREFERENCES = {
  mentor: [
    {
      key: 'email_on_student_replied_to_discussion_notification',
      label: 'A student replies to a discussion I am mentoring',
      value: true,
    },
  ],
  student: [
    {
      key: 'email_on_mentor_started_discussion_notification',
      label: 'A mentor starts mentoring my solution',
      value: true,
    },
  ],
  forum: [
    {
      key: 'email_on_forum_mention_notification',
      label: 'Someone mentions me on the forum',
      value: true,
    },
  ],
  achievements: [
    {
      key: 'email_on_acquired_badge_notification',
      label: 'I unlock a new badge',
      value: false,
    },
  ],
  misc: [
    {
      key: 'receive_product_updates',
      label: 'Big updates to Exercism',
      value: true,
    },
  ],
}

let body: unknown = null
let status = 200

const server = setupServer(
  rest.patch(LINKS.update, async (req, res, ctx) => {
    body = req.body
    return res(ctx.status(status), ctx.json({}))
  })
)

beforeAll(() => server.listen())
afterAll(() => server.close())

beforeEach(() => {
  body = null
  status = 200
})

const renderForm = (preferences = PREFERENCES) =>
  render(
    <CommunicationPreferencesForm
      defaultPreferences={preferences}
      links={LINKS}
    />
  )

test('shows each group with its preferences', () => {
  renderForm()

  expect(
    screen.getByRole('heading', { name: 'Mentoring (as a mentor)' })
  ).toBeInTheDocument()
  expect(
    screen.getByRole('heading', { name: 'Mentoring (as a student)' })
  ).toBeInTheDocument()
  expect(screen.getByRole('heading', { name: 'Forum' })).toBeInTheDocument()
  expect(
    screen.getByRole('heading', { name: 'Achievements' })
  ).toBeInTheDocument()
  expect(screen.getByRole('heading', { name: 'Misc' })).toBeInTheDocument()

  expect(
    screen.getByRole('switch', { name: 'I unlock a new badge' })
  ).toHaveAttribute('aria-checked', 'false')
  expect(
    screen.getByRole('switch', { name: 'Big updates to Exercism' })
  ).toHaveAttribute('aria-checked', 'true')
})

test('leaves out a group with no preferences', () => {
  renderForm({ ...PREFERENCES, forum: [] })

  expect(screen.queryByRole('heading', { name: 'Forum' })).toBeNull()
  expect(screen.getByRole('heading', { name: 'Misc' })).toBeInTheDocument()
})

test('saves a preference as soon as it is toggled', async () => {
  renderForm()

  const toggle = screen.getByRole('switch', { name: 'I unlock a new badge' })
  await userEvent.click(toggle)

  expect(toggle).toHaveAttribute('aria-checked', 'true')
  await waitFor(() =>
    expect(body).toEqual({
      communication_preferences: { email_on_acquired_badge_notification: true },
    })
  )
  await waitFor(() => expect(toggle).toBeEnabled())
  expect(toggle).toHaveAttribute('aria-checked', 'true')
})

test('puts the preference back and shows an error if saving fails', async () => {
  status = 500
  renderForm()

  const toggle = screen.getByRole('switch', { name: 'Big updates to Exercism' })
  await userEvent.click(toggle)

  expect(
    await screen.findByText(
      'Your preference could not be saved. Please try again.'
    )
  ).toBeInTheDocument()
  expect(toggle).toHaveAttribute('aria-checked', 'true')
})
