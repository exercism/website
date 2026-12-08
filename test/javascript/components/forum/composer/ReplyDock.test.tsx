import React from 'react'
import { act, render, screen } from '@testing-library/react'
import { ReplyDock } from '@/components/forum/composer/ReplyDock'
import { useReplyDock } from '@/hooks/forum/use-reply-dock'

jest.mock('@inertiajs/react', () => ({ router: { reload: jest.fn() } }))
jest.mock('@/components/forum/composer/Composer', () => ({
  Composer: () => null,
}))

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
  act(() => {
    useReplyDock.setState({
      target: { thread: { id: 7, slug: 'a-thread', title: 'A thread' } },
      draft: null,
    })
  })
  render(<ReplyDock />)
  const grip = screen.getByRole('separator', { name: 'Resize the composer' })
  expect(grip).toHaveAttribute('aria-valuenow', '450')

  resizeWindow(500)

  // The window's height less the gap kept above the dock.
  expect(grip).toHaveAttribute('aria-valuenow', '404')
})
