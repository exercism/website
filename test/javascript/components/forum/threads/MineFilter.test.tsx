import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { MineFilter } from '@/components/forum/threads/MineFilter'
import type { MineFilter as Mine, ThreadStatus } from '@/components/forum/types'

jest.mock('@inertiajs/react', () => ({ router: { get: jest.fn() } }))

const hrefFor = (mine: Mine[], status: ThreadStatus | null) =>
  `/forum?mine=${mine.join(',')}&status=${status ?? ''}`

const visited = () => (router.get as jest.Mock).mock.calls.map(([href]) => href)

describe('MineFilter', () => {
  beforeEach(() => (router.get as jest.Mock).mockClear())

  it('keeps the first of two quick choices', () => {
    render(<MineFilter selected={[]} status={null} hrefFor={hrefFor} />)
    fireEvent.click(screen.getByRole('button', { name: 'Filter' }))

    fireEvent.click(screen.getByLabelText(/Started by me/))
    fireEvent.click(screen.getByLabelText(/I'm watching/))
    fireEvent.click(screen.getByLabelText(/^Unsolved/))

    expect(visited()).toEqual([
      '/forum?mine=started&status=',
      '/forum?mine=started,watching&status=',
      '/forum?mine=started,watching&status=unsolved',
    ])
  })

  it('starts again from the list once it arrives', () => {
    const { rerender } = render(
      <MineFilter selected={[]} status={null} hrefFor={hrefFor} />
    )
    fireEvent.click(screen.getByRole('button', { name: 'Filter' }))
    fireEvent.click(screen.getByLabelText(/Started by me/))

    rerender(
      <MineFilter selected={['involved']} status="solved" hrefFor={hrefFor} />
    )
    fireEvent.click(screen.getByLabelText(/I'm watching/))

    expect(visited()[1]).toBe('/forum?mine=involved,watching&status=solved')
  })
})
