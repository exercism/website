import { renderHook } from '@testing-library/react'
import { usePage } from '@inertiajs/react'
import { useForumCrumbs } from '@/components/forum/layout/use-forum-crumbs'

jest.mock('@inertiajs/react', () => ({ usePage: jest.fn() }))

const mockPage = (component: string, props: Record<string, unknown>) =>
  (usePage as jest.Mock).mockReturnValue({ component, props })

const building = {
  id: 'building',
  slug: 'building-exercism',
  path: 'building-exercism',
  name: 'Building Exercism',
}
type Named = { slug: string; title: string }
const thread = (
  track: Named | null,
  exercise: Named | null = null,
  isTrackSpecific = true
) => ({
  id: 7,
  slug: 'a-thread',
  title: 'A thread',
  category: {
    id: 'building_tooling',
    slug: 'tooling',
    path: 'building-exercism/tooling',
    name: 'Tooling',
    isTrackSpecific,
    parent: building,
  },
  track,
  exercise,
})
const labels = (crumbs: { label: string }[]) => crumbs.map((c) => c.label)

describe('useForumCrumbs', () => {
  it("ends with the thread's track, without the thread itself", () => {
    mockPage('Forum/Threads/Show', {
      thread: thread({ slug: 'ruby', title: 'Ruby' }),
    })
    const { result } = renderHook(() => useForumCrumbs())

    expect(labels(result.current)).toEqual([
      'Community Forum',
      'Building Exercism',
      'Tooling',
      'Ruby',
    ])
  })

  it("ends with the thread's exercise, after its track", () => {
    mockPage('Forum/Threads/Show', {
      thread: thread(
        { slug: 'ruby', title: 'Ruby' },
        { slug: 'bob', title: 'Bob' }
      ),
    })
    const { result } = renderHook(() => useForumCrumbs())

    expect(result.current.slice(3)).toEqual([
      { label: 'Ruby', href: '/forum/building-exercism/tooling/ruby' },
      { label: 'Bob', href: '/forum/building-exercism/tooling/ruby/bob' },
    ])
  })

  it('leaves out the track in a category not about tracks', () => {
    mockPage('Forum/Threads/Show', {
      thread: thread({ slug: 'ruby', title: 'Ruby' }, null, false),
    })
    const { result } = renderHook(() => useForumCrumbs())

    expect(labels(result.current)).toEqual([
      'Community Forum',
      'Building Exercism',
      'Tooling',
    ])
  })

  it('ends with General only for a reader who came from that list', () => {
    mockPage('Forum/Threads/Index', { track: 'general' })
    const { result, rerender } = renderHook(() => useForumCrumbs())
    mockPage('Forum/Threads/Show', { thread: thread(null) })
    rerender()

    expect(result.current[3]).toEqual({
      label: 'General',
      href: '/forum/building-exercism/tooling/general',
    })

    mockPage('Forum/Threads/Index', { track: null })
    rerender()
    mockPage('Forum/Threads/Show', { thread: thread(null) })
    rerender()

    expect(labels(result.current)).toEqual([
      'Community Forum',
      'Building Exercism',
      'Tooling',
    ])
  })
})
