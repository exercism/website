import React from 'react'
import { fireEvent, render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { SearchModal } from '@/components/forum/search/SearchModal'

jest.mock('@inertiajs/react', () => ({
  usePage: () => ({ version: 'v1' }),
}))
jest.mock('@/hooks/forum/use-viewer', () => ({
  useViewer: () => ({ handle: 'iHiD' }),
}))
jest.mock('@/hooks/forum/use-track-exercises', () => ({
  useTrackExercises: () => null,
}))
jest.mock('@/components/forum/search/SearchResults', () => ({
  SearchResults: ({ results }: { results: { thread: { id: number } }[] }) => (
    <a href="#result">Threads {results.map((r) => r.thread.id).join(', ')}</a>
  ),
}))

const page = (id: number) => ({
  results: {
    results: [{ thread: { id }, post: null }],
    meta: { currentPage: id, totalCount: 2, totalPages: 2 },
  },
})

describe('SearchModal', () => {
  const realFetch = window.fetch
  const fetched = jest.fn()
  beforeEach(() => {
    fetched.mockReset().mockImplementation(async (path: string) => ({
      ok: true,
      json: async () => ({
        props: !path.includes('q=')
          ? { categories: [] }
          : path.includes('nothing')
          ? { results: { results: [], meta: { totalCount: 0, totalPages: 0 } } }
          : page(path.includes('page=2') ? 2 : 1),
      }),
    }))
    window.fetch = fetched
  })
  afterEach(() => {
    window.fetch = realFetch
  })

  it('searches with the filters and shows the results in the modal', async () => {
    const onClose = jest.fn()
    render(<SearchModal initialText="mutex" onClose={onClose} />)
    fireEvent.click(await screen.findByLabelText('Threads I started'))

    // It searches again by itself.
    await waitFor(() =>
      expect(fetched).toHaveBeenLastCalledWith(
        '/forum/search?q=in%3Astarted+mutex',
        expect.anything()
      )
    )
    expect(await screen.findByText('Threads 1')).toBeInTheDocument()
    expect(screen.getByText('2 results')).toBeInTheDocument()
    expect(onClose).not.toHaveBeenCalled()

    fireEvent.click(screen.getByText('Threads 1'))
    expect(onClose).toHaveBeenCalled()
  })

  it('replaces the results with another page, from its top', async () => {
    const scrollIntoView = jest.fn()
    Element.prototype.scrollIntoView = scrollIntoView
    const onClose = jest.fn()
    render(<SearchModal initialText="mutex" onClose={onClose} />)
    await screen.findByText('Threads 1')
    expect(scrollIntoView).not.toHaveBeenCalled()

    fireEvent.click(screen.getByRole('button', { name: 'Page 2' }))

    expect(await screen.findByText('Threads 2')).toBeInTheDocument()
    expect(screen.queryByText('Threads 1')).toBeNull()
    expect(scrollIntoView).toHaveBeenCalledTimes(1)
    expect(onClose).not.toHaveBeenCalled()

    // The focus stays in the modal, so Escape still closes it.
    await userEvent.keyboard('{Escape}')
    expect(onClose).toHaveBeenCalled()
  })

  it('offers to try again when the results fail to load', async () => {
    const succeed = fetched.getMockImplementation()
    fetched.mockImplementation(async (path: string) =>
      path.includes('q=') ? { ok: false, status: 429 } : succeed?.(path)
    )
    render(<SearchModal initialText="mutex" onClose={jest.fn()} />)
    const retry = await screen.findByRole('button', { name: 'Try again' })

    fetched.mockImplementation(succeed)
    fireEvent.click(retry)

    expect(await screen.findByText('Threads 1')).toBeInTheDocument()
    expect(screen.queryByRole('alert')).toBeNull()
  })

  it('stays open and offers to try again when the filters fail to load', async () => {
    const realLocation = window.location
    const assign = jest.fn()
    delete (window as any).location
    ;(window as any).location = new URL('https://exercism.org/forum')
    ;(window as any).location.assign = assign
    const succeed = fetched.getMockImplementation()
    fetched.mockImplementation(async (path: string) =>
      path.includes('q=') ? succeed?.(path) : { ok: false, status: 500 }
    )
    render(<SearchModal initialText="mutex" onClose={jest.fn()} />)
    const retry = await screen.findByRole('button', { name: 'Try again' })
    expect(
      screen.getByText("We couldn't load the filters.")
    ).toBeInTheDocument()
    await screen.findByText('Threads 1')

    fetched.mockImplementation(succeed)
    fireEvent.click(retry)

    expect(
      await screen.findByLabelText('Threads I started')
    ).toBeInTheDocument()
    expect(assign).not.toHaveBeenCalled()
    ;(window as any).location = realLocation
  })

  describe('when the page is older than the server', () => {
    const realLocation = window.location
    let assign: jest.Mock
    beforeEach(() => {
      assign = jest.fn()
      delete (window as any).location
      ;(window as any).location = new URL('https://exercism.org/forum')
      ;(window as any).location.assign = assign
    })
    afterEach(() => {
      ;(window as any).location = realLocation
    })

    it('loads the search page in full with the search', async () => {
      const succeed = fetched.getMockImplementation()
      fetched.mockImplementation(async (path: string) =>
        path.includes('q=') ? { ok: false, status: 409 } : succeed?.(path)
      )
      render(<SearchModal initialText="mutex" onClose={jest.fn()} />)

      await waitFor(() =>
        expect(assign).toHaveBeenCalledWith('/forum/search?q=mutex')
      )
      expect(screen.queryByRole('button', { name: 'Try again' })).toBeNull()
    })

    it('opens the filters on the search page with the search, if they fail', async () => {
      const succeed = fetched.getMockImplementation()
      fetched.mockImplementation(async (path: string) =>
        path.includes('q=') ? succeed?.(path) : { ok: false, status: 409 }
      )
      render(<SearchModal initialText="mutex" onClose={jest.fn()} />)

      await waitFor(() =>
        expect(assign).toHaveBeenCalledWith('/forum/search?q=mutex#filters')
      )
      await screen.findByText('Threads 1')
    })
  })

  it('shows the filters as bubbles, which the fields follow', async () => {
    render(
      <SearchModal
        initialText="#bugs @alice mutex"
        thisCategory="#bugs"
        onClose={jest.fn()}
      />
    )
    const handle = await screen.findByLabelText('Posted by')
    expect(screen.getByText('This category')).toBeInTheDocument()
    expect(screen.getByLabelText('Search for')).toHaveValue('mutex')
    expect(handle).toHaveValue('alice')

    fireEvent.click(screen.getByRole('button', { name: 'Remove @alice' }))
    expect(handle).toHaveValue('')

    fireEvent.change(handle, { target: { value: 'bob' } })
    expect(screen.getByText('@bob')).toBeInTheDocument()
  })

  it('keeps the commas and spaces typed in Posted by', async () => {
    render(<SearchModal initialText="mutex" onClose={jest.fn()} />)
    const handle = await screen.findByLabelText('Posted by')

    fireEvent.change(handle, { target: { value: 'alice,' } })
    expect(handle).toHaveValue('alice,')
    fireEvent.change(handle, { target: { value: 'alice, b' } })
    expect(handle).toHaveValue('alice, b')
    expect(screen.getByText('@alice')).toBeInTheDocument()
    expect(screen.getByText('@b')).toBeInTheDocument()
  })

  it('opens the filters in a drawer, and keeps the results', async () => {
    render(<SearchModal initialText="nothing" onClose={jest.fn()} />)

    expect(await screen.findByText('No matches found')).toBeInTheDocument()
    const button = screen.getByRole('button', { name: 'Filters' })
    expect(button).toHaveAttribute('aria-expanded', 'false')
    fireEvent.click(button)

    expect(button).toHaveAttribute('aria-expanded', 'true')
    expect(screen.getByText('No matches found')).toBeInTheDocument()
    fireEvent.click(screen.getByRole('button', { name: 'Search' }))
    expect(button).toHaveAttribute('aria-expanded', 'false')
  })

  it('clears the text and the results with the X', async () => {
    render(<SearchModal initialText="mutex" onClose={jest.fn()} />)
    await screen.findByText('Threads 1')

    fireEvent.click(screen.getByRole('button', { name: 'Clear the search' }))

    expect(screen.getByLabelText('Search for')).toHaveValue('')
    expect(screen.queryByText('Threads 1')).toBeNull()
    expect(
      await screen.findByLabelText('Threads I started')
    ).toBeInTheDocument()
  })
})
