import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { SearchForm } from '@/components/forum/search/SearchForm'

jest.mock('@inertiajs/react', () => ({ router: { visit: jest.fn() } }))

const query = {
  q: 'borrow',
  category: null,
  track: null,
  resolved: false,
  after: '2026-12-01',
  before: null,
}

describe('SearchForm', () => {
  beforeEach(() => jest.clearAllMocks())

  it('shows the dates of the search', () => {
    render(<SearchForm categories={[]} tracks={[]} query={query} />)

    expect(screen.getByLabelText('Posted after')).toHaveValue('2026-12-01')
    expect(screen.getByLabelText('Posted before')).toHaveValue('')
  })

  it('searches with the dates', () => {
    render(<SearchForm categories={[]} tracks={[]} query={query} />)

    fireEvent.change(screen.getByLabelText('Posted before'), {
      target: { value: '2026-12-05' },
    })
    fireEvent.click(screen.getByRole('button', { name: 'Search' }))

    expect(router.visit).toHaveBeenCalledWith(
      '/forum/search?q=borrow&after=2026-12-01&before=2026-12-05',
      expect.anything()
    )
  })
})
