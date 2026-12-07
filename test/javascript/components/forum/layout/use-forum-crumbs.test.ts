import { renderHook } from '@testing-library/react'
import { usePage } from '@inertiajs/react'
import { useForumCrumbs } from '@/components/forum/layout/use-forum-crumbs'

jest.mock('@inertiajs/react', () => ({ usePage: jest.fn() }))

const mockPage = (component: string, props: Record<string, unknown>) =>
  (usePage as jest.Mock).mockReturnValue({ component, props })

const building = {
  id: 4,
  slug: 'building-exercism',
  path: 'building-exercism',
  name: 'Building Exercism',
}
const thread = (track: { slug: string; title: string } | null) => ({
  id: 7,
  slug: 'a-thread',
  title: 'A thread',
  category: {
    id: 11,
    slug: 'tooling',
    path: 'building-exercism/tooling',
    name: 'Tooling',
    parent: building,
  },
  track,
})
const labels = (crumbs: { label: string }[]) => crumbs.map((c) => c.label)

describe('useForumCrumbs', () => {
  it("ends with the thread's track, without the thread itself", () => {
    mockPage('Forum/Threads/Show', {
      thread: thread({ slug: 'ruby', title: 'Ruby' }),
    })
    const { result } = renderHook(() => useForumCrumbs())

    expect(labels(result.current)).toEqual([
      'Forum',
      'Building Exercism',
      'Tooling',
      'Ruby',
    ])
  })

  it('ends with General only for a reader who came from that list', () => {
    mockPage('Forum/Threads/Index', { track: 'general' })
    const { result, rerender } = renderHook(() => useForumCrumbs())
    mockPage('Forum/Threads/Show', { thread: thread(null) })
    rerender()

    expect(result.current[3]).toEqual({
      label: 'General',
      href: '/forum/c/building-exercism/tooling?track=general',
    })

    mockPage('Forum/Threads/Index', { track: null })
    rerender()
    mockPage('Forum/Threads/Show', { thread: thread(null) })
    rerender()

    expect(labels(result.current)).toEqual([
      'Forum',
      'Building Exercism',
      'Tooling',
    ])
  })
})
