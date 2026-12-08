import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { SearchFiltersModal } from '@/components/forum/search/SearchFiltersModal'

jest.mock('@inertiajs/react', () => ({
  usePage: () => ({ version: 'v1' }),
}))
jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: () => null }))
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

describe('SearchFiltersModal', () => {
  const realFetch = window.fetch
  const fetched = jest.fn()
  beforeEach(() => {
    fetched.mockReset().mockImplementation(async (path: string) => ({
      ok: true,
      json: async () => ({
        props: !path.includes('q=')
          ? { categories: [], tracks: [] }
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
    render(<SearchFiltersModal initialText="mutex" onClose={onClose} />)
    fireEvent.click(await screen.findByLabelText('Titles only'))
    fireEvent.click(screen.getByRole('button', { name: 'Search' }))

    expect(await screen.findByText('Threads 1')).toBeInTheDocument()
    expect(fetched).toHaveBeenLastCalledWith(
      '/forum/search?q=mutex+in%3Atitle',
      expect.anything()
    )
    expect(screen.getByText('2 results')).toBeInTheDocument()
    expect(onClose).not.toHaveBeenCalled()

    fireEvent.click(screen.getByRole('button', { name: 'Show more' }))
    expect(await screen.findByText('Threads 1, 2')).toBeInTheDocument()

    fireEvent.click(screen.getByText('Threads 1, 2'))
    expect(onClose).toHaveBeenCalled()
  })

  it('can open with results, and go back to the filters', async () => {
    render(
      <SearchFiltersModal
        initialText="nothing"
        showResults
        onClose={jest.fn()}
      />
    )

    expect(await screen.findByText(/Nothing matched/)).toBeInTheDocument()
    fireEvent.click(screen.getByRole('button', { name: 'Change filters' }))
    expect(await screen.findByLabelText('Titles only')).toBeInTheDocument()
  })

  it('clears the text and the results with the X', async () => {
    render(
      <SearchFiltersModal initialText="mutex" showResults onClose={jest.fn()} />
    )
    await screen.findByText('Threads 1')

    fireEvent.click(screen.getByRole('button', { name: 'Clear the search' }))

    expect(screen.getByLabelText('Search for')).toHaveValue('')
    expect(screen.queryByText('Threads 1')).toBeNull()
    expect(await screen.findByLabelText('Titles only')).toBeInTheDocument()
  })
})
