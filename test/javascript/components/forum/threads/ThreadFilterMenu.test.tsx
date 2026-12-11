import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { ThreadFilterMenu } from '@/components/forum/threads/ThreadFilterMenu'
import type { MineFilter as Mine, ThreadStatus } from '@/components/forum/types'

import { fetchFilterCounts } from '@/utils/forum/api'

jest.mock('@inertiajs/react', () => ({ router: { get: jest.fn() } }))
jest.mock('@/utils/forum/api', () => ({ fetchFilterCounts: jest.fn() }))
jest.mock('@/utils/forum/report-error', () => ({ reportError: jest.fn() }))

const mockFetchFilterCounts = fetchFilterCounts as jest.MockedFunction<
  typeof fetchFilterCounts
>
const COUNTS = {
  mine: { started: 2, involved: 5, watching: 3 },
  status: { unresolved: 6, resolved: 4 },
}

// The list's URL with both the user's own choices and the status.
const statusHref = (mine: Mine[], status: ThreadStatus | null) =>
  `/forum?mine=${mine.join(',')}&status=${status ?? ''}`

const visited = () => (router.get as jest.Mock).mock.calls.map(([href]) => href)

describe('ThreadFilterMenu', () => {
  beforeEach(() => {
    ;(router.get as jest.Mock).mockClear()
    mockFetchFilterCounts.mockReset()
    mockFetchFilterCounts.mockResolvedValue(COUNTS)
  })

  const hrefFor = (selected: string[]) => `/forum?mine=${selected.join(',')}`

  const openMenu = () =>
    fireEvent.click(screen.getByRole('button', { name: /Filter/ }))

  it('turns a choice on, keeping the others', () => {
    render(
      <ThreadFilterMenu
        selected={['started']}
        status={null}
        hrefFor={hrefFor}
      />
    )

    openMenu()
    fireEvent.click(screen.getByRole('checkbox', { name: "I'm watching" }))

    expect(router.get).toHaveBeenCalledWith(
      '/forum?mine=started,watching',
      {},
      expect.objectContaining({ preserveState: true })
    )
  })

  it('turns a choice off', () => {
    render(
      <ThreadFilterMenu
        selected={['started', 'watching']}
        status={null}
        hrefFor={hrefFor}
      />
    )

    openMenu()
    const started = screen.getByRole('checkbox', { name: 'Started by me' })
    expect(started).toBeChecked()
    fireEvent.click(started)

    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=watching',
      {},
      expect.anything()
    )
  })

  it('says how many are on, and clears them', () => {
    render(
      <ThreadFilterMenu
        selected={['started', 'watching']}
        status={null}
        hrefFor={hrefFor}
      />
    )

    expect(screen.getByRole('button', { name: /Filter/ })).toHaveTextContent(
      '2'
    )
    openMenu()
    fireEvent.click(screen.getByRole('button', { name: 'Clear' }))

    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=',
      {},
      expect.anything()
    )
  })

  it('lists resolved or unresolved threads, one at a time', () => {
    render(
      <ThreadFilterMenu
        selected={['started']}
        status="resolved"
        hrefFor={(mine, status) => `/forum?mine=${mine}&status=${status}`}
      />
    )

    openMenu()
    expect(screen.getByRole('checkbox', { name: 'Resolved' })).toBeChecked()
    fireEvent.click(screen.getByRole('checkbox', { name: 'Unresolved' }))
    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=started&status=unresolved',
      {},
      expect.anything()
    )

    // Each choice starts from the last one asked for, Unresolved here.
    fireEvent.click(screen.getByRole('checkbox', { name: 'Resolved' }))
    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=started&status=resolved',
      {},
      expect.anything()
    )
    fireEvent.click(screen.getByRole('checkbox', { name: 'Resolved' }))
    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=started&status=null',
      {},
      expect.anything()
    )
  })

  it('closes on Escape', () => {
    render(<ThreadFilterMenu selected={[]} status={null} hrefFor={hrefFor} />)

    openMenu()
    fireEvent.keyDown(document, { key: 'Escape' })

    expect(screen.queryByRole('checkbox')).toBeNull()
  })

  it('keeps the first of two quick choices', () => {
    render(
      <ThreadFilterMenu selected={[]} status={null} hrefFor={statusHref} />
    )
    fireEvent.click(screen.getByRole('button', { name: 'Filter' }))

    fireEvent.click(screen.getByLabelText(/Started by me/))
    fireEvent.click(screen.getByLabelText(/I'm watching/))
    fireEvent.click(screen.getByLabelText(/^Unresolved/))

    expect(visited()).toEqual([
      '/forum?mine=started&status=',
      '/forum?mine=started,watching&status=',
      '/forum?mine=started,watching&status=unresolved',
    ])
  })

  it('starts again from the list once it arrives', () => {
    const { rerender } = render(
      <ThreadFilterMenu selected={[]} status={null} hrefFor={statusHref} />
    )
    fireEvent.click(screen.getByRole('button', { name: 'Filter' }))
    fireEvent.click(screen.getByLabelText(/Started by me/))

    rerender(
      <ThreadFilterMenu
        selected={['involved']}
        status="resolved"
        hrefFor={statusHref}
      />
    )
    fireEvent.click(screen.getByLabelText(/I'm watching/))

    expect(visited()[1]).toBe('/forum?mine=involved,watching&status=resolved')
  })

  it('fetches the counts for the list when it opens', async () => {
    render(
      <ThreadFilterMenu
        selected={['started']}
        status={null}
        hrefFor={hrefFor}
      />
    )
    expect(mockFetchFilterCounts).not.toHaveBeenCalled()

    openMenu()

    // Each count is different, so each one names its choice.
    expect(await screen.findByText('3')).toBeInTheDocument()
    for (const count of ['2', '5', '6', '4']) {
      expect(screen.getByText(count)).toBeInTheDocument()
    }
    expect(mockFetchFilterCounts).toHaveBeenCalledWith('/forum?mine=started')
  })

  it('fetches no counts for a signed-out visitor', () => {
    render(
      <ThreadFilterMenu
        selected={[]}
        status={null}
        hrefFor={hrefFor}
        onChoose={jest.fn()}
      />
    )

    openMenu()

    expect(mockFetchFilterCounts).not.toHaveBeenCalled()
  })
})
