import React from 'react'
import { fireEvent, render, screen } from '@testing-library/react'
import { SearchHelp } from '@/components/forum/search/SearchHelp'

describe('SearchHelp', () => {
  it('returns the focus to its button when Escape closes it', () => {
    render(<SearchHelp />)
    const button = screen.getByRole('button', { name: 'Search tips' })
    fireEvent.click(button)
    expect(screen.getByRole('region', { name: 'Search tips' })).toBeVisible()
    expect(button).not.toHaveFocus()

    fireEvent.keyDown(document, { key: 'Escape' })

    expect(screen.queryByRole('region', { name: 'Search tips' })).toBeNull()
    expect(button).toHaveFocus()
  })

  it('lists the filters, joined by "or"', () => {
    render(<SearchHelp />)
    fireEvent.click(screen.getByRole('button', { name: 'Search tips' }))

    // Each filter is its own piece of code, joined in plain text.
    const region = screen.getByRole('region')
    expect(region).toHaveTextContent('@alice or user:alice')
    expect(screen.getByText('@alice', { selector: 'code' })).toBeVisible()
    expect(screen.getByText('user:alice', { selector: 'code' })).toBeVisible()
    expect(region).toHaveTextContent(
      'status:open, locked, resolved, unresolved or noreplies'
    )
    expect(region).toHaveTextContent(
      'after: starts at the beginning of that period'
    )
    expect(screen.getByText('after:', { selector: 'code' })).toBeVisible()
    expect(screen.getByRole('region')).toHaveTextContent(
      'Use “quotes” for a phrase, or for either word and -word to leave one out.'
    )
  })
})
