import React from 'react'
import { act, fireEvent, render, screen } from '@testing-library/react'
import { QuickSearch } from '@/components/forum/search/QuickSearch'
import { fetchQuickSearch } from '@/utils/forum/api'

jest.mock('@/components/forum/search/SearchModal', () => ({
  SearchModal: ({ initialText }: { initialText: string }) => (
    <p>Results for: {initialText}</p>
  ),
}))
jest.mock('@/components/forum/search/FilterFields', () => ({
  FilterFields: ({
    value,
    onChange,
  }: {
    value: string
    onChange: (value: string) => void
  }) => (
    <input
      aria-label="Fields"
      value={value}
      onChange={(event) => onChange(event.target.value)}
    />
  ),
}))
jest.mock('@/utils/forum/api', () => ({ fetchQuickSearch: jest.fn() }))

const using = { kind: 'category', label: 'Programming', insert: '#using' }

const box = () => screen.getByRole('combobox')
const bubbles = () =>
  screen
    .queryAllByRole('button', { name: /^Remove/ })
    .map((button) => button.getAttribute('aria-label')?.replace('Remove ', ''))

async function type(text: string) {
  fireEvent.change(box(), { target: { value: text } })
  await act(async () => {
    jest.advanceTimersByTime(500)
  })
}

describe('QuickSearch', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    jest.useFakeTimers()
    ;(fetchQuickSearch as jest.Mock).mockResolvedValue({
      threads: [],
      suggestions: [using],
    })
  })
  afterEach(() => jest.useRealTimers())

  it('returns the focus to the filters button when Escape closes them', () => {
    render(<QuickSearch />)
    const button = screen.getByRole('button', { name: 'Filters' })
    fireEvent.click(button)
    const fields = screen.getByLabelText('Fields')
    fields.focus()

    fireEvent.keyDown(fields, { key: 'Escape' })

    expect(screen.queryByLabelText('Fields')).toBeNull()
    expect(button).toHaveFocus()
  })

  it('lists nothing for words, and shows the results with Enter', async () => {
    render(<QuickSearch />)

    await type('borrow track:ruby')
    await type('borrow')
    ;(fetchQuickSearch as jest.Mock).mockClear()
    await type('borrow checker')
    expect(fetchQuickSearch).not.toHaveBeenCalled()
    expect(screen.queryByRole('listbox')).toBeNull()

    fireEvent.submit(screen.getByRole('search'))
    expect(screen.getByText('Results for: borrow checker')).toBeInTheDocument()
  })

  it('makes a filter at the end of the text a bubble with Enter', async () => {
    render(<QuickSearch />)
    await type('borrow track:ruby')

    fireEvent.submit(screen.getByRole('search'))

    expect(bubbles()).toEqual(['track:ruby'])
    expect(
      screen.getByText('Results for: borrow track:ruby')
    ).toBeInTheDocument()
  })

  it('clears the text and the filters', async () => {
    render(<QuickSearch />)
    const clear = () => screen.queryByRole('button', { name: /Clear/ })
    expect(clear()).toBeNull()

    await type('@iHiD borrow')
    fireEvent.click(clear() as HTMLElement)

    expect(box()).toHaveValue('')
    expect(box()).toHaveFocus()
    expect(bubbles()).toEqual([])
    expect(clear()).toBeNull()
  })

  it('turns the word being typed into a bubble for a suggestion', async () => {
    render(<QuickSearch />)

    await type('borrow #us')
    expect(fetchQuickSearch).toHaveBeenCalledWith('#us')
    fireEvent.click(screen.getByRole('option', { name: 'Programming' }))

    expect(box()).toHaveValue('borrow ')
    expect(bubbles()).toEqual(['#using'])
  })

  it('chooses a suggestion with the arrow keys and Enter', async () => {
    render(<QuickSearch />)
    await type('#us')

    fireEvent.keyDown(box(), { key: 'ArrowDown' })
    fireEvent.keyDown(box(), { key: 'Enter' })

    expect(bubbles()).toEqual(['#using'])
    expect(screen.queryByText(/Results for/)).toBeNull()
  })

  it('closes the suggestions with Escape', async () => {
    render(<QuickSearch />)
    await type('#us')

    fireEvent.keyDown(box(), { key: 'Escape' })

    expect(screen.queryByRole('listbox')).toBeNull()
  })

  it('turns a typed filter into a bubble at the next space', async () => {
    render(<QuickSearch />)

    await type('@iHiD')
    expect(bubbles()).toEqual([])
    await type('@iHiD ')
    expect(bubbles()).toEqual(['@iHiD'])
    expect(box()).toHaveValue('')

    await type('borrow status:later ')
    expect(bubbles()).toEqual(['@iHiD'])
  })

  describe('in a category', () => {
    const scope = { key: 'thread-32', filter: '#bugs' }

    it('keeps the search to it, with a bubble', async () => {
      render(<QuickSearch scope={scope} />)
      expect(bubbles()).toEqual(['This category'])
      await type('runner')

      fireEvent.submit(screen.getByRole('search'))

      expect(screen.getByText('Results for: #bugs runner')).toBeInTheDocument()
    })

    it('searches all threads once Backspace removes the bubble', async () => {
      render(<QuickSearch scope={scope} />)
      fireEvent.keyDown(box(), { key: 'Backspace' })
      expect(bubbles()).toEqual([])
      expect(box()).toHaveAttribute('placeholder', 'Search all threads')
      await type('runner')

      fireEvent.submit(screen.getByRole('search'))

      expect(screen.getByText('Results for: runner')).toBeInTheDocument()
    })

    it('makes way for another category', async () => {
      render(<QuickSearch scope={scope} />)

      await type('#programming ')

      expect(bubbles()).toEqual(['#programming'])
    })

    it('has fields that add and remove bubbles', async () => {
      render(<QuickSearch scope={scope} />)
      await type('runner')
      fireEvent.click(screen.getByRole('button', { name: 'Filters' }))
      const fields = screen.getByLabelText('Fields')
      expect(fields).toHaveValue('#bugs runner')

      fireEvent.change(fields, { target: { value: '#bugs runner @bob' } })
      expect(bubbles()).toEqual(['This category', '@bob'])
      expect(box()).toHaveValue('runner ')

      fireEvent.change(fields, { target: { value: 'runner #building' } })
      expect(bubbles()).toEqual(['#building'])

      fireEvent.change(fields, { target: { value: '#bugs' } })
      expect(bubbles()).toEqual(['This category'])
    })

    it('opens the fields with Enter when there is nothing to search for', () => {
      render(<QuickSearch scope={scope} />)

      fireEvent.submit(screen.getByRole('search'))

      expect(screen.getByLabelText('Fields')).toBeInTheDocument()
      expect(screen.queryByText(/Results for/)).toBeNull()
    })
  })

  it("starts with the search page's search, and searches in place", () => {
    const onSearch = jest.fn()
    render(<QuickSearch initialQuery="@alice check" onSearch={onSearch} />)
    expect(box()).toHaveValue('check')
    expect(bubbles()).toEqual(['@alice'])

    fireEvent.submit(screen.getByRole('search'))

    expect(onSearch).toHaveBeenCalledWith('@alice check')
    expect(screen.queryByText(/Results for:/)).toBeNull()
  })
})
