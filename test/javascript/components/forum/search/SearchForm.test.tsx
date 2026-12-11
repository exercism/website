import React from 'react'
import { fireEvent, render, screen, within } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { SearchForm } from '@/components/forum/search/SearchForm'
import { useViewer } from '@/hooks/forum/use-viewer'
import { useTrackExercises } from '@/hooks/forum/use-track-exercises'
import type { ForumCategory } from '@/components/forum/types'

jest.mock('@inertiajs/react', () => ({ router: { visit: jest.fn() } }))
jest.mock('@/hooks/forum/use-viewer', () => ({ useViewer: jest.fn() }))
jest.mock('@/hooks/forum/use-track-exercises', () => ({
  useTrackExercises: jest.fn(() => null),
}))

function category(
  id: string,
  name: string,
  path: string,
  extra: Partial<ForumCategory> = {}
): ForumCategory {
  return {
    id,
    slug: path.split('/').pop() as string,
    path,
    name,
    description: '',
    parentId: null,
    threadsCount: 0,
    audience: 'everyone',
    isModeratorsOnlyThreads: false,
    isTrackSpecific: false,
    isLocaleSpecific: false,
    subcategories: [],
    ...extra,
  }
}

const categories = [
  category('using', 'Using', 'using'),
  category('building', 'Building', 'building', {
    subcategories: [
      category('building_website', 'Website', 'building/website', {
        parentId: 'building',
      }),
    ],
  }),
]
const mockTracks = [
  { slug: 'ruby', title: 'Ruby', iconUrl: 'https://example.test/ruby.svg' },
]
jest.mock('@/hooks/forum/use-forum-tracks', () => ({
  useForumTracks: () => mockTracks,
}))

function renderForm(q = 'borrow') {
  return render(<SearchForm categories={categories} query={{ q }} />)
}

const box = () => screen.getByRole('searchbox') as HTMLInputElement
const openPanel = () =>
  fireEvent.click(screen.getByRole('button', { name: 'Advanced search' }))

describe('SearchForm', () => {
  beforeEach(() => {
    jest.clearAllMocks()
    ;(useViewer as jest.Mock).mockReturnValue({ isModerator: false })
  })

  it('shows the text of the search, filters included', () => {
    renderForm('borrow track:ruby')

    expect(box().value).toBe('borrow track:ruby')
  })

  it('keeps the advanced panel closed until it is asked for', () => {
    renderForm()

    expect(screen.queryByRole('group', { name: 'Track' })).toBeNull()
    openPanel()
    expect(screen.getByRole('group', { name: 'Track' })).toBeInTheDocument()
  })

  it('shows the filters in the text as the fields of the panel', () => {
    renderForm(
      'borrow #building:website track:ruby after:2026-12-01 min_posts:3'
    )
    openPanel()

    expect(
      within(screen.getByRole('group', { name: 'Category' })).getByText(
        /› Website$/
      )
    ).toBeInTheDocument()
    expect(
      within(screen.getByRole('group', { name: 'Track' })).getByText('Ruby')
    ).toBeInTheDocument()
    expect(screen.getByLabelText('Posted after')).toHaveValue('2026-12-01')
    expect(screen.getByLabelText('Posted before')).toHaveValue('')
    expect(screen.getByLabelText('At least this many posts')).toHaveValue(3)
  })

  it('writes a field of the panel into the text', () => {
    renderForm()
    openPanel()

    fireEvent.change(screen.getByLabelText('Posted before'), {
      target: { value: '2026-12-05' },
    })
    fireEvent.change(screen.getByLabelText('Posted by'), {
      target: { value: 'alice' },
    })
    fireEvent.click(screen.getByLabelText('Threads I started'))

    expect(box().value).toBe('borrow before:2026-12-05 @alice in:started')
  })

  it('takes a filter out of the text when its field is cleared', () => {
    renderForm('borrow before:2026-12-05 in:started')
    openPanel()

    fireEvent.change(screen.getByLabelText('Posted before'), {
      target: { value: '' },
    })
    fireEvent.click(screen.getByLabelText('Threads I started'))

    expect(box().value).toBe('borrow')
  })

  it('updates the panel when the text is typed', () => {
    renderForm()
    openPanel()

    fireEvent.change(box(), { target: { value: 'borrow before:2026-12-09' } })

    expect(screen.getByLabelText('Posted before')).toHaveValue('2026-12-09')
  })

  it('writes the Before field as the same day in the text', () => {
    renderForm('borrow')
    openPanel()

    fireEvent.change(screen.getByLabelText('Posted before'), {
      target: { value: '2026-03-15' },
    })

    expect(box().value).toBe('borrow before:2026-03-15')
    expect(screen.getByLabelText('Posted before')).toHaveValue('2026-03-15')
  })

  it('leaves a date that is not a day in the text and the field empty', () => {
    renderForm('borrow after:7')
    openPanel()

    expect(screen.getByLabelText('Posted after')).toHaveValue('')
    expect(box().value).toBe('borrow after:7')
  })

  it('offers the personal options only to people who are signed in', () => {
    ;(useViewer as jest.Mock).mockReturnValue(null)
    renderForm()
    openPanel()

    expect(screen.getByLabelText('Posted by')).toBeInTheDocument()
    expect(screen.queryByLabelText('Threads I started')).toBeNull()
  })

  it('offers the exercises of the track to people who are signed out', () => {
    ;(useViewer as jest.Mock).mockReturnValue(null)
    ;(useTrackExercises as jest.Mock).mockReturnValue([
      { slug: 'bob', title: 'Bob' },
    ])
    renderForm('borrow track:ruby')
    openPanel()

    expect(useTrackExercises).toHaveBeenCalledWith('ruby')
    expect(screen.getByText('Any exercise')).toBeInTheDocument()
  })

  it('offers them to a signed-in user', () => {
    renderForm()
    openPanel()

    fireEvent.click(screen.getByLabelText('Threads I posted in'))

    expect(box().value).toBe('borrow in:posted')
  })

  it('searches with one q', () => {
    renderForm()
    openPanel()
    fireEvent.change(screen.getByLabelText('Posted before'), {
      target: { value: '2026-12-05' },
    })
    fireEvent.click(screen.getByRole('button', { name: 'Search' }))

    expect(router.visit).toHaveBeenCalledWith(
      '/forum/search?q=borrow+before%3A2026-12-05',
      expect.anything()
    )
  })

  it('lists the filters in the search tips', () => {
    renderForm()

    expect(screen.queryByRole('region', { name: 'Search tips' })).toBeNull()
    fireEvent.click(screen.getByRole('button', { name: 'Search tips' }))
    const tips = screen.getByRole('region', { name: 'Search tips' })
    expect(within(tips).getByText('started:@alice')).toBeInTheDocument()
    expect(within(tips).getByText(/with:images/)).toBeInTheDocument()

    fireEvent.keyDown(document, { key: 'Escape' })
    expect(screen.queryByRole('region', { name: 'Search tips' })).toBeNull()
  })
})
