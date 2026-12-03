import { act, renderHook } from '@testing-library/react'
import { useModerationAction } from '@/hooks/moderation/use-moderation-action'
import { fetchJSON } from '@/utils/fetch-json'
import { requestPropsReload } from '@/utils/moderation/reload-props'

const mockShowFlash = jest.fn()
jest.mock('@/components/admin/Flash', () => ({
  useFlash: () => ({ flash: null, showFlash: mockShowFlash }),
}))
jest.mock('@/utils/fetch-json', () => ({ fetchJSON: jest.fn() }))
jest.mock('@/utils/moderation/reload-props', () => ({
  requestPropsReload: jest.fn(),
}))

const mockedFetchJSON = fetchJSON as jest.Mock

// fetchJSON throws the response when the API answers with an error.
function errorResponse(
  status: number,
  error: Record<string, string>
): Response {
  return new Response(JSON.stringify({ error }), {
    status,
    headers: { 'Content-Type': 'application/json' },
  })
}

async function run(url: string, options = {}): Promise<boolean> {
  const { result } = renderHook(() => useModerationAction())
  let worked = false
  await act(async () => {
    worked = await result.current.run(url, options)
  })

  return worked
}

beforeEach(() => jest.clearAllMocks())

test('sends the decision, shows the message and reloads the props', async () => {
  mockedFetchJSON.mockResolvedValue({ message: 'bob is approved.' })

  const worked = await run('/api/v2/moderation/users/bob/approve', {
    body: { reason: 'Fine' },
  })

  expect(worked).toBe(true)
  expect(mockedFetchJSON).toHaveBeenCalledWith(
    '/api/v2/moderation/users/bob/approve',
    { method: 'POST', body: '{"reason":"Fine"}' }
  )
  expect(mockShowFlash).toHaveBeenCalledWith('notice', 'bob is approved.')
  expect(requestPropsReload).toHaveBeenCalledWith(1500)
})

test('says so gently when another moderator got there first, and reloads at once', async () => {
  mockedFetchJSON.mockRejectedValue(
    errorResponse(409, {
      type: 'moderation_already_handled',
      message: 'Someone has already dealt with this.',
    })
  )

  const worked = await run('/api/v2/moderation/items/3/approve')

  expect(worked).toBe(false)
  expect(mockShowFlash).toHaveBeenCalledWith(
    'notice',
    'Someone has already dealt with this.'
  )
  expect(requestPropsReload).toHaveBeenCalledWith()
})

test('shows other errors as alerts', async () => {
  mockedFetchJSON.mockRejectedValue(
    errorResponse(400, {
      type: 'moderation_user_cannot_be_restricted',
      message: 'That user cannot be restricted.',
    })
  )

  await run('/api/v2/moderation/users')

  expect(mockShowFlash).toHaveBeenCalledWith(
    'alert',
    'That user cannot be restricted.'
  )
})

test('shows a general message when the answer has none', async () => {
  mockedFetchJSON.mockRejectedValue(new Response(null, { status: 429 }))

  await run('/api/v2/moderation/users')

  expect(mockShowFlash).toHaveBeenCalledWith(
    'alert',
    'That did not work. Please try again.'
  )
})

test('does nothing if the moderator cancels the confirmation', async () => {
  jest.spyOn(window, 'confirm').mockReturnValue(false)

  const worked = await run('/api/v2/moderation/users/bob/disable', {
    confirm: 'Disable bob?',
  })

  expect(worked).toBe(false)
  expect(window.confirm).toHaveBeenCalledWith('Disable bob?')
  expect(mockedFetchJSON).not.toHaveBeenCalled()
})
