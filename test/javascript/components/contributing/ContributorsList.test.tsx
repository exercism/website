import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom/extend-expect'
import ContributorsList from '@/components/contributing/ContributorsList'
import type { Track } from '@/components/types'
import { useList } from '@/hooks/use-list'
import { usePaginatedRequestQuery } from '@/hooks/request-query'
import { scrollToElementWithinContainer } from '@/utils/scroll-into-view'

jest.mock('@/hooks/use-list')
jest.mock('@/hooks/request-query')
jest.mock('@/hooks/use-query-params', () => ({ useQueryParams: jest.fn() }))
jest.mock('@/utils/scroll-into-view', () => ({
  scrollToElementWithinContainer: jest.fn(),
}))

const tracks: Track[] = [
  {
    slug: 'ruby',
    title: 'Ruby',
    iconUrl: '',
    course: false,
    numConcepts: 0,
    numExercises: 0,
    numSolutions: 0,
    links: { self: '', exercises: '', concepts: '' },
  },
]

const renderWithPeriod = (period: string | undefined) => {
  const request = {
    endpoint: '/api/v2/contributors',
    query: { period },
    options: {},
  }
  ;(useList as jest.Mock).mockReturnValue({
    request,
    setPage: jest.fn(),
    setQuery: jest.fn(),
  })
  ;(usePaginatedRequestQuery as jest.Mock).mockReturnValue({
    status: 'success',
    data: undefined,
    isFetching: false,
    error: null,
  })

  return render(<ContributorsList request={request} tracks={tracks} />)
}

beforeEach(() => {
  ;(scrollToElementWithinContainer as jest.Mock).mockClear()
})

test('scrolls the selected period tab into view within its strip', () => {
  renderWithPeriod(undefined)

  const allTime = screen.getByRole('button', { name: 'All time' })
  expect(allTime).toHaveClass('selected')

  expect(scrollToElementWithinContainer).toHaveBeenCalledTimes(1)
  const [element, strip, axis] = (scrollToElementWithinContainer as jest.Mock)
    .mock.calls[0]
  expect(element).toBe(allTime)
  expect(strip).toHaveClass('tabs')
  expect(strip).toContainElement(allTime)
  expect(axis).toBe('X')
})

test('scrolls to whichever period is selected', () => {
  renderWithPeriod('year')

  const lastYear = screen.getByRole('button', { name: 'Last year' })
  expect(lastYear).toHaveClass('selected')
  expect(scrollToElementWithinContainer).toHaveBeenCalledWith(
    lastYear,
    expect.anything(),
    'X'
  )
})
