import React from 'react'
import { fireEvent, render, screen, within } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { CategoryCards } from '@/components/forum/threads/CategoryCards'
import type { ForumCategory } from '@/components/forum/types'

// The cards, which hold the selected category's dropdowns on a wide screen. A
// phone has a dropdown of the categories instead, with the track dropdown
// under it, and CSS hides those on a wide screen.
const cards = () => within(screen.getByTestId('category-cards'))

jest.mock('@inertiajs/react', () => ({
  Link: ({
    only,
    preserveState,
    ...props
  }: { only?: string[]; preserveState?: boolean } & Record<
    string,
    unknown
  >) => <a {...props} />,
  router: { get: jest.fn() },
}))
jest.mock('@/hooks/forum/use-forum-tracks', () => ({
  useForumTracks: () => mockTracks,
}))

function category(
  id: string,
  name: string,
  extra: Partial<ForumCategory> = {}
): ForumCategory {
  const slug = name.toLowerCase().replace(/ /g, '-')
  return {
    id,
    slug,
    path: slug,
    name,
    description: `About ${name}`,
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

const website = category('building_website', 'Website', {
  parentId: 'building',
  path: 'building/website',
  isTrackSpecific: true,
  isLocaleSpecific: false,
})
const building = category('building', 'Building', {
  path: 'building',
  isTrackSpecific: true,
  isLocaleSpecific: false,
  subcategories: [
    category('building_tooling', 'Tooling', {
      parentId: 'building',
      path: 'building/tooling',
    }),
    website,
  ],
})
const categories = [
  category('using', 'Using', { isTrackSpecific: true }),
  building,
]
const mockTracks = [
  {
    slug: 'python',
    title: 'Python',
    iconUrl: 'https://example.test/python.svg',
  },
  { slug: 'ruby', title: 'Ruby', iconUrl: 'https://example.test/ruby.svg' },
]

function renderFilters(
  props: Partial<React.ComponentProps<typeof CategoryCards>> = {}
) {
  return render(
    <CategoryCards
      categories={categories}
      category={null}
      counts={{
        all: 9,
        categories: [
          { id: 'using', count: 5 },
          { id: 'building', count: 4 },
        ],
      }}
      track={null}
      selectedTrack={null}
      mine={[]}
      status={null}
      order="latest"
      filter={null}
      {...props}
    />
  )
}

describe('CategoryCards', () => {
  beforeEach(() => jest.clearAllMocks())

  it('shows a card for all threads and each category, with what waits in it', () => {
    const { unmount } = renderFilters({
      counts: {
        all: 5,
        categories: [
          { id: 'using', count: 5 },
          { id: 'building', count: 0 },
        ],
      },
    })

    const all = screen.getByRole('link', { name: /All threads/ })
    expect(all).toHaveAttribute('href', '/forum')
    expect(all).toHaveAttribute('aria-current', 'page')
    const using = screen.getByRole('link', { name: /Using/ })
    expect(using).toHaveAttribute('href', '/forum/using')
    expect(using).toHaveTextContent('5 unread or new')
    expect(
      screen.getByRole('link', { name: /Building/ })
    ).not.toHaveTextContent('unread')
    unmount()

    renderFilters({ counts: null })
    expect(screen.queryByText('unread or new')).toBeNull()
  })

  it("keeps the 'mine' choice but drops the track when a category is chosen", () => {
    renderFilters({ mine: ['started'], track: 'ruby', category: categories[0] })

    expect(screen.getByRole('link', { name: /Building/ })).toHaveAttribute(
      'href',
      '/forum/building?mine=started'
    )
  })

  it("shows Building's areas in a dropdown, keeping the track", () => {
    renderFilters({ category: website, track: 'ruby' })

    const areas = cards().getByRole('group', { name: 'Area of Building' })
    expect(areas).toHaveTextContent('Website')
    fireEvent.click(within(areas).getByRole('button'))
    fireEvent.click(within(areas).getByRole('radio', { name: 'All areas' }))

    expect(router.get).toHaveBeenCalledWith(
      '/forum/building/ruby',
      {},
      expect.objectContaining({ preserveState: true })
    )
  })

  it('keeps the exercise when the area changes', () => {
    renderFilters({ category: website, track: 'ruby', exercise: 'bob' })

    const areas = cards().getByRole('group', { name: 'Area of Building' })
    fireEvent.click(within(areas).getByRole('button'))
    fireEvent.click(within(areas).getByRole('radio', { name: 'All areas' }))

    expect(router.get).toHaveBeenCalledWith(
      '/forum/building/ruby/bob',
      {},
      expect.objectContaining({ preserveState: true })
    )
  })

  it('shows no areas or track for a category that is not selected', () => {
    renderFilters({ category: categories[0] })

    expect(cards().queryByRole('group', { name: /Area/ })).toBeNull()
    expect(cards().getAllByRole('group', { name: 'Track' })).toHaveLength(1)
  })

  it('shows no track filter when the category is not about tracks', () => {
    renderFilters({
      categories: [category('off_topic', 'Off-topic')],
      category: category('off_topic', 'Off-topic'),
    })

    expect(cards().queryByRole('group', { name: 'Track' })).toBeNull()
  })

  it('shows a language filter in place of the track for an area about languages', () => {
    const translation = category('support_translation', 'Translation', {
      parentId: 'building',
      path: 'building/translation',
      isLocaleSpecific: true,
      locales: [
        { code: 'de', name: 'Deutsch (German)' },
        { code: 'pt-BR', name: 'português do Brasil (Brazilian Portuguese)' },
      ],
    })
    renderFilters({ category: translation, track: 'ruby' })

    expect(cards().queryByRole('group', { name: 'Track' })).toBeNull()
    const picker = cards().getByRole('group', { name: 'Language' })
    expect(picker).toHaveTextContent('Any language')
    fireEvent.click(within(picker).getByRole('button'))
    fireEvent.click(within(picker).getByRole('radio', { name: /Deutsch/ }))

    expect(router.get).toHaveBeenCalledWith(
      '/forum/building/translation/de',
      {},
      expect.objectContaining({ preserveState: true })
    )
  })

  it('changes the track with a partial reload of the list', () => {
    renderFilters({ category: categories[0] })

    const picker = cards().getByRole('group', { name: 'Track' })
    expect(picker).toHaveTextContent('Any track')
    fireEvent.click(within(picker).getByRole('button'))
    expect(within(picker).queryByRole('radio', { name: /General/ })).toBeNull()
    fireEvent.click(within(picker).getByRole('radio', { name: /Ruby/ }))

    expect(router.get).toHaveBeenCalledWith(
      '/forum/using/ruby',
      {},
      expect.objectContaining({
        only: expect.arrayContaining(['threads', 'counts']),
        preserveState: true,
      })
    )
  })

  it("has a phone's dropdown of categories, with each one's areas under it", () => {
    renderFilters({ category: building, track: 'ruby' })

    const phone = screen.getByRole('group', { name: 'Categories' })
    expect(phone).toHaveTextContent('Building')
    fireEvent.click(within(phone).getByRole('button'))
    expect(within(phone).getByRole('radio', { name: 'Tooling' })).toBeTruthy()

    // An area keeps the track.
    fireEvent.click(within(phone).getByRole('radio', { name: 'Website' }))
    expect(router.get).toHaveBeenLastCalledWith(
      '/forum/building/website/ruby',
      {},
      expect.objectContaining({ preserveState: true })
    )

    // A category drops it.
    fireEvent.click(within(phone).getByRole('button'))
    fireEvent.click(within(phone).getByRole('radio', { name: /Using/ }))
    expect(router.get).toHaveBeenLastCalledWith(
      '/forum/using',
      {},
      expect.objectContaining({ preserveState: true })
    )
  })
})
