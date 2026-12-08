import React from 'react'
import { fireEvent, render, screen, within } from '@testing-library/react'
import { router } from '@inertiajs/react'
import { ThreadFilters } from '@/components/forum/threads/ThreadFilters'
import { MineFilter } from '@/components/forum/threads/MineFilter'
import type { ForumCategory } from '@/components/forum/types'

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
    subcategories: [],
    ...extra,
  }
}

const website = category('building_website', 'Website', {
  parentId: 'building',
  path: 'building/website',
  isTrackSpecific: true,
})
const building = category('building', 'Building', {
  path: 'building',
  isTrackSpecific: true,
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
const tracks = [
  {
    slug: 'python',
    title: 'Python',
    iconUrl: 'https://example.test/python.svg',
  },
  { slug: 'ruby', title: 'Ruby', iconUrl: 'https://example.test/ruby.svg' },
]

function renderFilters(
  props: Partial<React.ComponentProps<typeof ThreadFilters>> = {}
) {
  return render(
    <ThreadFilters
      categories={categories}
      category={null}
      counts={{
        all: 9,
        categories: [
          { id: 'using', count: 5 },
          { id: 'building', count: 4 },
        ],
      }}
      tracks={tracks}
      track={null}
      mine={[]}
      status={null}
      order="latest"
      filter={null}
      {...props}
    />
  )
}

describe('ThreadFilters', () => {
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

    const areas = screen.getByRole('group', { name: 'Area of Building' })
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

    const areas = screen.getByRole('group', { name: 'Area of Building' })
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

    expect(screen.queryByRole('group', { name: /Area/ })).toBeNull()
    expect(screen.getAllByRole('group', { name: 'Track' })).toHaveLength(1)
  })

  it('shows no track filter when the category is not about tracks', () => {
    renderFilters({
      categories: [category('off_topic', 'Off-topic')],
      category: category('off_topic', 'Off-topic'),
    })

    expect(screen.queryByRole('group', { name: 'Track' })).toBeNull()
  })

  it('changes the track with a partial reload of the list', () => {
    renderFilters({ category: categories[0] })

    const picker = screen.getByRole('group', { name: 'Track' })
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

  it('folds the cards behind a button on a phone', () => {
    renderFilters()

    const toggle = screen.getByRole('button', {
      name: 'Categories and filters',
    })
    expect(toggle).toHaveAttribute('aria-expanded', 'false')
    fireEvent.click(toggle)
    expect(toggle).toHaveAttribute('aria-expanded', 'true')
  })
})

describe('MineFilter', () => {
  const hrefFor = (selected: string[]) => `/forum?mine=${selected.join(',')}`

  const openMenu = () =>
    fireEvent.click(screen.getByRole('button', { name: /Filter/ }))

  it('turns a choice on, keeping the others', () => {
    render(
      <MineFilter selected={['started']} status={null} hrefFor={hrefFor} />
    )

    openMenu()
    fireEvent.click(screen.getByRole('checkbox', { name: "I'm watching" }))

    expect(router.get).toHaveBeenCalledWith(
      '/forum?mine=started,watching',
      {},
      expect.objectContaining({ preserveState: true })
    )
  })

  it('turns a choice off', () => {
    render(
      <MineFilter
        selected={['started', 'watching']}
        status={null}
        hrefFor={hrefFor}
      />
    )

    openMenu()
    const started = screen.getByRole('checkbox', { name: 'Started by me' })
    expect(started).toBeChecked()
    fireEvent.click(started)

    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=watching',
      {},
      expect.anything()
    )
  })

  it('says how many are on, and clears them', () => {
    render(
      <MineFilter
        selected={['started', 'watching']}
        status={null}
        hrefFor={hrefFor}
      />
    )

    expect(screen.getByRole('button', { name: /Filter/ })).toHaveTextContent(
      '2'
    )
    openMenu()
    fireEvent.click(screen.getByRole('button', { name: 'Clear' }))

    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=',
      {},
      expect.anything()
    )
  })

  it('lists solved or unsolved threads, one at a time', () => {
    render(
      <MineFilter
        selected={['started']}
        status="solved"
        hrefFor={(mine, status) => `/forum?mine=${mine}&status=${status}`}
      />
    )

    openMenu()
    expect(screen.getByRole('checkbox', { name: 'Solved' })).toBeChecked()
    fireEvent.click(screen.getByRole('checkbox', { name: 'Unsolved' }))
    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=started&status=unsolved',
      {},
      expect.anything()
    )

    // Each choice starts from the last one asked for, Unsolved here.
    fireEvent.click(screen.getByRole('checkbox', { name: 'Solved' }))
    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=started&status=solved',
      {},
      expect.anything()
    )
    fireEvent.click(screen.getByRole('checkbox', { name: 'Solved' }))
    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=started&status=null',
      {},
      expect.anything()
    )
  })

  it('closes on Escape', () => {
    render(<MineFilter selected={[]} status={null} hrefFor={hrefFor} />)

    openMenu()
    fireEvent.keyDown(document, { key: 'Escape' })

    expect(screen.queryByRole('checkbox')).toBeNull()
  })
})
