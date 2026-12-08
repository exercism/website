import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { SearchFiltersModal } from '@/components/forum/search/SearchFiltersModal'

jest.mock('@inertiajs/react', () => ({
  router: { visit: jest.fn() },
  usePage: () => ({ version: 'v1' }),
}))
jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: () => null }))
jest.mock('@/hooks/forum/use-track-exercises', () => ({
  useTrackExercises: () => null,
}))

it('loads the filters, changes the search with them and searches', async () => {
  const fetched = jest.fn().mockResolvedValue({
    ok: true,
    json: async () => ({ props: { categories: [], tracks: [] } }),
  })
  const realFetch = window.fetch
  window.fetch = fetched
  const onClose = jest.fn()
  render(<SearchFiltersModal initialText="mutex" onClose={onClose} />)

  fireEvent.click(await screen.findByLabelText('Titles only'))
  fireEvent.click(screen.getByRole('button', { name: 'Search' }))

  expect(fetched.mock.calls[0][0]).toBe('/forum/search')
  expect(onClose).toHaveBeenCalled()
  expect(router.visit).toHaveBeenCalledWith('/forum/search?q=mutex+in%3Atitle')
  window.fetch = realFetch
})
