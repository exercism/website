import React from 'react'
import { act, fireEvent, render, screen } from '@testing-library/react'
import { ReplyDock } from '@/components/forum/composer/ReplyDock'
import { useReplyDock } from '@/hooks/forum/use-reply-dock'

jest.mock('@inertiajs/react', () => ({ router: { reload: jest.fn() } }))
jest.mock('@/components/forum/composer/Composer', () => ({
  Composer: () => null,
}))

function openDock() {
  act(() => {
    useReplyDock.setState({
      target: { thread: { id: 7, slug: 'a-thread', title: 'A thread' } },
      draft: null,
    })
  })
  render(<ReplyDock />)
  return screen.getByRole('separator', { name: 'Resize the composer' })
}

beforeEach(() => localStorage.clear())

function resizeWindow(height: number) {
  Object.defineProperty(window, 'innerHeight', {
    configurable: true,
    value: height,
  })
  act(() => {
    window.dispatchEvent(new Event('resize'))
  })
}

it('fits the dock to a window that gets shorter', () => {
  resizeWindow(1000)
  const grip = openDock()
  expect(grip).toHaveAttribute('aria-valuenow', '450')

  resizeWindow(500)

  // The window's height less the gap kept above the dock.
  expect(grip).toHaveAttribute('aria-valuenow', '404')
})

it('grows with the up arrow and keeps the height for next time', () => {
  resizeWindow(1000)
  const grip = openDock()

  fireEvent.keyDown(grip, { key: 'ArrowUp' })

  expect(grip).toHaveAttribute('aria-valuenow', '490')
  expect(localStorage.getItem('forum:reply-dock-height')).toBe('490')
})
