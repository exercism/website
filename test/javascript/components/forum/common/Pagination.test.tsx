import React from 'react'
import { render, screen } from '@testing-library/react'
import '@testing-library/jest-dom'
import { Pagination, pagesToShow } from '@/components/forum/common/Pagination'

jest.mock('@inertiajs/react', () => ({
  Link: ({
    children,
    only: _only,
    ...props
  }: React.AnchorHTMLAttributes<HTMLAnchorElement> & { only?: string[] }) => (
    <a {...props}>{children}</a>
  ),
}))

describe('pagesToShow', () => {
  test('numbers every page of a short list', () => {
    expect(pagesToShow(1, 3)).toEqual([1, 2, 3])
  })

  test('collapses long gaps to an ellipsis', () => {
    expect(pagesToShow(6, 12)).toEqual([1, null, 5, 6, 7, null, 12])
  })

  test('shows a single missing page in place of an ellipsis', () => {
    expect(pagesToShow(4, 12)).toEqual([1, 2, 3, 4, 5, null, 12])
  })
})

describe('Pagination', () => {
  const hrefFor = (page: number) => `/t/1?page=${page}`

  test('renders nothing for one page', () => {
    const { container } = render(
      <Pagination
        meta={{ currentPage: 1, totalPages: 1 } as never}
        hrefFor={hrefFor}
        only={[]}
      />
    )
    expect(container).toBeEmptyDOMElement()
  })

  test('links to the other pages and Next, and marks the current one', () => {
    render(
      <Pagination
        meta={{ currentPage: 1, totalPages: 3 } as never}
        hrefFor={hrefFor}
        only={[]}
      />
    )
    expect(screen.getByRole('link', { name: 'Page 2' })).toHaveAttribute(
      'href',
      '/t/1?page=2'
    )
    expect(screen.getByRole('link', { name: 'Page 3' })).toBeInTheDocument()
    expect(screen.getByRole('link', { name: 'Next' })).toHaveAttribute(
      'href',
      '/t/1?page=2'
    )
    expect(screen.queryByRole('link', { name: 'Previous' })).toBeNull()
    expect(screen.getByText('1')).toHaveAttribute('aria-current', 'page')
  })
})
