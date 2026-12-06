import React from 'react'
import { act, fireEvent, render, screen } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { QuickSearch } from '@/components/forum/layout/QuickSearch'
import { fetchQuickSearch } from '@/utils/forum/api'

jest.mock('@inertiajs/react', () => ({
  Link: ({ children, href }: { children: React.ReactNode; href: string }) => (
    <a href={href}>{children}</a>
  ),
  router: { visit: jest.fn() },
}))
jest.mock('@/utils/forum/api', () => ({ fetchQuickSearch: jest.fn() }))

const thread = {
  id: 7,
  title: 'Borrow checker trouble',
  path: '/forum/t/borrow-checker-trouble/7',
  category: 'Using Exercism',
  isResolved: true,
}

const box = () => screen.getByRole('combobox')

async function type(text: string) {
  fireEvent.change(box(), { target: { value: text } })
  await act(async () => {
    jest.advanceTimersByTime(300)
  })
}

describe('QuickSearch', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    jest.useFakeTimers()
    ;(fetchQuickSearch as jest.Mock).mockResolvedValue({
      threads: [thread],
      suggestions: [],
    })
  })
  afterEach(() => jest.useRealTimers())

  it('waits for a pause in typing before it asks', async () => {
    render(<QuickSearch />)

    fireEvent.change(box(), { target: { value: 'bor' } })
    fireEvent.change(box(), { target: { value: 'borrow' } })
    await act(async () => {
      jest.advanceTimersByTime(100)
    })
    expect(fetchQuickSearch).not.toHaveBeenCalled()

    await act(async () => {
      jest.advanceTimersByTime(300)
    })
    expect(fetchQuickSearch).toHaveBeenCalledTimes(1)
    expect(fetchQuickSearch).toHaveBeenCalledWith('borrow')
  })

  it('does not ask for a single letter', async () => {
    render(<QuickSearch />)

    await type('b')

    expect(fetchQuickSearch).not.toHaveBeenCalled()
  })

  it('lists the matching threads, with a link to the full search', async () => {
    render(<QuickSearch />)

    await type('borrow')

    expect(
      screen.getByRole('option', { name: /Borrow checker trouble/ })
    ).toHaveTextContent('Using Exercism, resolved')
    expect(
      screen.getByRole('link', { name: 'See all results, with filters' })
    ).toHaveAttribute('href', '/forum/search?q=borrow')
  })

  it('opens a thread that is clicked', async () => {
    render(<QuickSearch />)
    await type('borrow')

    fireEvent.click(screen.getByRole('option', { name: /Borrow checker/ }))

    expect(router.visit).toHaveBeenCalledWith(thread.path)
  })

  it('replaces the word being typed with a suggestion', async () => {
    ;(fetchQuickSearch as jest.Mock).mockResolvedValue({
      threads: [],
      suggestions: [
        { kind: 'category', label: 'Using Exercism', insert: '#using' },
      ],
    })
    render(<QuickSearch />)

    await type('borrow #us')
    fireEvent.click(screen.getByRole('option', { name: 'Using Exercism' }))

    expect((box() as HTMLInputElement).value).toBe('borrow #using ')
  })

  it('moves through the list with the arrow keys and opens the choice with Enter', async () => {
    render(<QuickSearch />)
    await type('borrow')

    fireEvent.keyDown(box(), { key: 'ArrowDown' })
    fireEvent.submit(screen.getByRole('search'))

    expect(router.visit).toHaveBeenCalledWith(thread.path)
  })

  it('opens the full search with Enter when nothing is chosen', async () => {
    render(<QuickSearch />)
    await type('borrow track:ruby')

    fireEvent.submit(screen.getByRole('search'))

    expect(router.visit).toHaveBeenCalledWith(
      '/forum/search?q=borrow+track%3Aruby'
    )
  })

  it('closes with Escape', async () => {
    render(<QuickSearch />)
    await type('borrow')

    fireEvent.keyDown(box(), { key: 'Escape' })

    expect(screen.queryByRole('listbox')).toBeNull()
  })

  it('ignores a reply that arrives after a newer one', async () => {
    let resolveFirst: (value: unknown) => void = () => {}
    ;(fetchQuickSearch as jest.Mock)
      .mockImplementationOnce(
        () => new Promise((resolve) => (resolveFirst = resolve))
      )
      .mockResolvedValueOnce({
        threads: [{ ...thread, id: 8, title: 'Newer answer' }],
        suggestions: [],
      })
    render(<QuickSearch />)

    await type('borrow')
    await type('borrow checker')
    await act(async () => {
      resolveFirst({ threads: [thread], suggestions: [] })
    })

    expect(
      screen.getByRole('option', { name: /Newer answer/ })
    ).toBeInTheDocument()
    expect(
      screen.queryByRole('option', { name: /Borrow checker trouble/ })
    ).toBeNull()
  })
})
