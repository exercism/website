import React from 'react'
import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import '@testing-library/jest-dom/extend-expect'
import { MuteToggle } from '@/components/conversations/MuteToggle'
import { fetchJSON } from '@/utils/fetch-json'
import { router } from '@inertiajs/react'
import { copy } from './copy'

jest.mock('@/utils/fetch-json', () => ({ fetchJSON: jest.fn() }))
jest.mock('@inertiajs/react', () => ({ router: { reload: jest.fn() } }))
const mockFetch = fetchJSON as jest.Mock

test('mutes, then unmutes', async () => {
  mockFetch.mockResolvedValueOnce({ muted: true })
  mockFetch.mockResolvedValueOnce({ muted: false })
  render(<MuteToggle url="/mute" isMuted={false} copy={copy} />)

  await userEvent.click(screen.getByRole('button', { name: copy.mute }))

  expect(mockFetch).toHaveBeenLastCalledWith('/mute', {
    method: 'POST',
    body: undefined,
  })
  expect(
    await screen.findByRole('button', { name: copy.unmute })
  ).toHaveAttribute('aria-pressed', 'true')
  expect(screen.getByText(copy.mutedExplanation)).toBeInTheDocument()
  // The list beside the conversation shows it as muted.
  expect(router.reload).toHaveBeenCalledWith({ only: ['conversations'] })

  await userEvent.click(screen.getByRole('button', { name: copy.unmute }))

  expect(mockFetch).toHaveBeenLastCalledWith('/mute', {
    method: 'DELETE',
    body: undefined,
  })
  expect(await screen.findByRole('button', { name: copy.mute })).toBeEnabled()
})
