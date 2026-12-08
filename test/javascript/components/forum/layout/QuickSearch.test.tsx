import React from 'react'
import { act, fireEvent, render, screen } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { QuickSearch } from '@/components/forum/layout/QuickSearch'
import type { SearchScope } from '@/components/forum/layout/use-search-scopes'
import type { ForumPost } from '@/components/forum/types'
import { fetchQuickSearch } from '@/utils/forum/api'
import { jumpToPost } from '@/utils/forum/jump-to-post'

jest.mock('@inertiajs/react', () => ({
  Link: ({ children, href }: { children: React.ReactNode; href: string }) => (
    <a href={href}>{children}</a>
  ),
  router: { visit: jest.fn() },
}))
jest.mock('@/components/forum/search/SearchFiltersModal', () => ({
  SearchFiltersModal: ({
    initialText,
    showResults,
  }: {
    initialText: string
    showResults: boolean
  }) => (
    <p>
      {showResults ? 'Results' : 'Filters'} for: {initialText}
    </p>
  ),
}))
jest.mock('@/utils/forum/jump-to-post', () => ({ jumpToPost: jest.fn() }))
jest.mock('@/utils/forum/api', () => ({ fetchQuickSearch: jest.fn() }))

const thread = {
  id: 7,
  title: 'Borrow checker trouble',
  path: '/forum/t/borrow-checker-trouble/7',
  category: 'Programming',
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

  it('has a button that clears the text', async () => {
    render(<QuickSearch />)
    const clear = () => screen.queryByRole('button', { name: /Clear/ })
    expect(clear()).toBeNull()

    await type('borrow')
    fireEvent.click(clear()!)

    expect(box()).toHaveValue('')
    expect(box()).toHaveFocus()
    expect(clear()).toBeNull()
  })

  it('says when no threads match', async () => {
    ;(fetchQuickSearch as jest.Mock).mockResolvedValue({
      threads: [],
      suggestions: [],
    })
    render(<QuickSearch />)

    await type('zzz')

    expect(screen.getByRole('status')).toHaveTextContent('No threads match.')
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
    ).toHaveTextContent('Programming, solved')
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
        { kind: 'category', label: 'Programming', insert: '#using' },
      ],
    })
    render(<QuickSearch />)

    await type('borrow #us')
    fireEvent.click(screen.getByRole('option', { name: 'Programming' }))

    expect((box() as HTMLInputElement).value).toBe('borrow #using ')
  })

  it('moves through the list with the arrow keys and opens the choice with Enter', async () => {
    render(<QuickSearch />)
    await type('borrow')

    fireEvent.keyDown(box(), { key: 'ArrowDown' })
    fireEvent.submit(screen.getByRole('search'))

    expect(router.visit).toHaveBeenCalledWith(thread.path)
  })

  it('shows all the results with Enter when nothing is chosen', async () => {
    render(<QuickSearch />)
    await type('borrow track:ruby')

    fireEvent.submit(screen.getByRole('search'))

    expect(
      screen.getByText('Results for: borrow track:ruby')
    ).toBeInTheDocument()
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

  describe('with places to search in', () => {
    const post = (number: number, contentHtml: string) =>
      ({ number, contentHtml, author: { handle: 'alice' } } as ForumPost)
    const scopes: SearchScope[] = [
      {
        kind: 'thread',
        key: 'thread-32',
        label: 'Wrong line number',
        posts: [
          post(1, '<p>The runner is wrong.</p>'),
          post(2, '<p>Fixed!</p>'),
        ],
      },
      {
        kind: 'category',
        key: 'category-3',
        label: 'Bugs',
        filter: '#bugs',
        toneClass: '',
      },
      { kind: 'all', key: 'all-thread-32', label: 'All threads' },
    ]

    it('offers them when the box is clicked', () => {
      render(<QuickSearch scopes={scopes} />)
      expect(screen.queryByRole('listbox')).toBeNull()

      fireEvent.focus(box())

      expect(screen.getAllByRole('option').map((o) => o.textContent)).toEqual([
        'inWrong line number',
        'inBugs',
        'inAll threads',
      ])
    })

    it('adds the filter of a category to the search', async () => {
      render(<QuickSearch scopes={scopes} />)
      fireEvent.focus(box())
      fireEvent.click(screen.getByRole('option', { name: /Bugs/ }))
      expect(box()).toHaveAttribute('placeholder', 'Search in Bugs')

      await type('runner')
      expect(fetchQuickSearch).toHaveBeenCalledWith('#bugs runner')
      fireEvent.submit(screen.getByRole('search'))

      expect(screen.getByText('Results for: #bugs runner')).toBeInTheDocument()
    })

    it('opens the filters with the search so far', async () => {
      render(<QuickSearch scopes={scopes} />)
      fireEvent.focus(box())
      fireEvent.click(screen.getByRole('option', { name: /Bugs/ }))
      await type('runner')

      fireEvent.click(
        screen.getByRole('button', { name: 'Search with filters' })
      )

      expect(screen.getByText('Filters for: #bugs runner')).toBeInTheDocument()
    })

    it('finds posts in the thread without the server, and jumps to one', async () => {
      render(<QuickSearch scopes={scopes} />)
      expect(box()).toHaveAttribute('placeholder', 'Search in this thread')
      expect(screen.getByText('Search in this thread')).toBeInTheDocument()

      await type('RUNNER')
      fireEvent.click(screen.getByRole('option', { name: /alice, post 1/ }))

      expect(jumpToPost).toHaveBeenCalledWith(1)
      expect(fetchQuickSearch).not.toHaveBeenCalled()
    })

    it('can search all threads from a thread', async () => {
      render(<QuickSearch scopes={scopes} />)
      fireEvent.focus(box())
      fireEvent.click(screen.getByRole('option', { name: /All threads/ }))
      expect(box()).toHaveAttribute('placeholder', 'Search all threads')

      await type('runner')

      expect(fetchQuickSearch).toHaveBeenCalledWith('runner')
    })

    it('says when no post matches', async () => {
      render(<QuickSearch scopes={scopes} />)
      await type('banana')

      expect(
        screen.getByText('No posts on this page match.')
      ).toBeInTheDocument()
    })
  })
})
