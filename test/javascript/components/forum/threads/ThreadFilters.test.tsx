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
  id: number,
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
    isStaffOnly: false,
    isModeratorsOnlyThreads: false,
    isTrackSpecific: false,
    subcategories: [],
    ...extra,
  }
}

const website = category(11, 'Website', {
  parentId: 4,
  path: 'building/website',
  isTrackSpecific: true,
})
const building = category(4, 'Building', {
  path: 'building',
  isTrackSpecific: true,
  subcategories: [
    category(10, 'Tooling', { parentId: 4, path: 'building/tooling' }),
    website,
  ],
})
const categories = [category(1, 'Using', { isTrackSpecific: true }), building]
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
      counts={{ all: 9, categories: { '1': 5, '4': 4 } }}
      tracks={tracks}
      track={null}
      mine={[]}
      order="latest"
      filter={null}
      {...props}
    />
  )
}

describe('ThreadFilters', () => {
  beforeEach(() => jest.clearAllMocks())

  it('shows a card for all threads and each category, with the counts', () => {
    renderFilters()

    expect(screen.getByRole('link', { name: /All threads/ })).toHaveAttribute(
      'href',
      '/forum'
    )
    expect(screen.getByRole('link', { name: /All threads/ })).toHaveAttribute(
      'aria-current',
      'page'
    )
    const using = screen.getByRole('link', { name: /Using/ })
    expect(using).toHaveAttribute('href', '/forum/c/using')
    expect(using).toHaveTextContent('5')
    expect(screen.getByRole('link', { name: /Building/ })).toHaveTextContent(
      '4'
    )
  })

  it("keeps the 'mine' choice but drops the track when a category is chosen", () => {
    renderFilters({ mine: ['started'], track: 'ruby', category: categories[0] })

    expect(screen.getByRole('link', { name: /Building/ })).toHaveAttribute(
      'href',
      '/forum/c/building?mine=started'
    )
  })

  it("shows Building's areas, with the selected one pressed", () => {
    renderFilters({ category: website, track: 'ruby' })

    const areas = screen.getByRole('group', { name: 'Areas of Building' })
    expect(
      within(areas).getByRole('link', { name: 'Website' })
    ).toHaveAttribute('aria-current', 'page')
    expect(
      within(areas).getByRole('link', { name: 'All areas' })
    ).toHaveAttribute('href', '/forum/c/building?track=ruby')
  })

  it('shows no areas or track for a category that is not selected', () => {
    renderFilters({ category: categories[0] })

    expect(screen.queryByRole('group', { name: /Areas/ })).toBeNull()
    expect(screen.getAllByRole('group', { name: 'Track' })).toHaveLength(1)
  })

  it('shows no track filter when the category is not about tracks', () => {
    renderFilters({
      categories: [category(1, 'Off-topic')],
      category: category(1, 'Off-topic'),
    })

    expect(screen.queryByRole('group', { name: 'Track' })).toBeNull()
  })

  it('changes the track with a partial reload of the list', () => {
    renderFilters({ category: categories[0] })

    const picker = screen.getByRole('group', { name: 'Track' })
    expect(picker).toHaveTextContent('Any track')
    fireEvent.click(within(picker).getByRole('button'))
    fireEvent.click(within(picker).getByRole('radio', { name: /General/ }))

    expect(router.get).toHaveBeenCalledWith(
      '/forum/c/using?track=general',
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

  it('turns a choice on, keeping the others', () => {
    render(<MineFilter selected={['started']} hrefFor={hrefFor} />)

    fireEvent.click(screen.getByRole('button', { name: "I'm watching" }))

    expect(router.get).toHaveBeenCalledWith(
      '/forum?mine=started,watching',
      {},
      expect.objectContaining({ preserveState: true })
    )
  })

  it('turns a choice off', () => {
    render(<MineFilter selected={['started']} hrefFor={hrefFor} />)

    const started = screen.getByRole('button', { name: 'Started by me' })
    expect(started).toHaveAttribute('aria-pressed', 'true')
    fireEvent.click(started)

    expect(router.get).toHaveBeenLastCalledWith(
      '/forum?mine=',
      {},
      expect.anything()
    )
  })
})
